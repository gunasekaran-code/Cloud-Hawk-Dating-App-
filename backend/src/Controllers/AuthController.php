<?php
declare(strict_types=1);

namespace App\Controllers;

use App\{Auth, Db, Http, HttpException, Mailer, RateLimiter, Tokens, Validator};
use App\Models\{EmailCode, Profile, User};

final class AuthController
{
    public static function register(): void
    {
        RateLimiter::hit('register', Http::clientIp());

        // Step 0: only the account. Everything else is collected by the onboarding steps.
        $body = Http::body();
        $in = (new Validator($body))
            ->string('full_name', 2, 100)
            ->email('email')
            ->password('password')
            ->validate();

        if (!preg_match("/^[\p{L}\p{M} .'-]+$/u", $in['full_name'])) {
            throw new HttpException(422, 'Please fix the highlighted fields', ['full_name' => 'Use letters only']);
        }
        if (($body['confirm_password'] ?? null) !== $in['password']) {
            throw new HttpException(422, 'Please fix the highlighted fields', ['confirm_password' => 'Passwords do not match']);
        }
        if (($body['terms'] ?? false) !== true) {
            throw new HttpException(422, 'Please accept the Terms and Privacy Policy', ['terms' => 'Required']);
        }
        // First name = what other members see (editable in onboarding step 1)
        $firstName = mb_substr(explode(' ', $in['full_name'])[0], 0, 50);
        if (mb_strlen($firstName) < 2) $firstName = mb_substr($in['full_name'], 0, 50);

        $pdo = Db::pdo();
        $pdo->beginTransaction();
        try {
            if (User::emailTaken($in['email'])) {
                $pdo->rollBack();
                throw new HttpException(409, 'An account with this email already exists', ['email' => 'Email already registered']);
            }
            $uid = User::create($in['email'], $in['full_name'], $in['password']);
            Profile::create($uid, $firstName);
            $pdo->commit();
        } catch (\Throwable $e) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            throw $e;
        }

        Auth::login($uid);
        $mailSent = true;
        try {
            self::sendVerification($uid, $in['email']);
        } catch (\Throwable $e) {
            // Account exists; the member can press "Resend code" once mail works again.
            error_log('Amour: verification email failed: ' . $e->getMessage());
            $mailSent = false;
        }
        Http::json(['user' => ProfileController::loadOwn($uid), 'mail_sent' => $mailSent], 201);
    }

    // ---------------- Email verification ----------------

    private const CODE_TTL = 15 * 60;      // 6-digit code is valid for 15 minutes
    private const CODE_ATTEMPTS = 5;       // wrong tries before a new code is needed

    /** Sends a 6-digit code (typed in the sign-up flow) plus a backup confirmation link. */
    private static function sendVerification(int $uid, string $email): void
    {
        $code = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);
        EmailCode::put($uid, $code, self::CODE_TTL);
        $token = Tokens::create($uid, 'verify_email', 48 * 3600);
        $link  = APP_CONFIG['app_url'] . '/verify-email?token=' . $token;
        Mailer::send($email, "Your Amour code: $code",
            "Welcome to Amour!\n\nYour verification code is:\n\n$code\n\n" .
            "Enter it in the app to confirm your email. The code is valid for 15 minutes.\n" .
            "You can also confirm with the button below (valid for 48 hours).\n\n" .
            "If you did not create this account, you can ignore this email.",
            $link, 'Confirm my email');
    }

    public static function resendVerification(): void
    {
        $uid = Auth::require();
        RateLimiter::hit('email', 'verify:' . $uid);
        $u = User::emailInfo($uid);
        if ($u['email_verified_at'] !== null) {
            Http::json(['ok' => true, 'already_verified' => true]);
        }
        self::sendVerification($uid, $u['email']);
        Http::json(['ok' => true]);
    }

    /** Confirms the email with the 6-digit code from the sign-up email. */
    public static function verifyCode(): void
    {
        $uid = Auth::require();
        RateLimiter::hit('login', 'code:' . $uid);
        $code = preg_replace('/\D/', '', (string) (Http::body()['code'] ?? ''));

        if (User::isEmailVerified($uid)) {
            Http::json(['user' => ProfileController::loadOwn($uid)]);
        }
        $row = EmailCode::find($uid);
        if (!$row || !(int) $row['valid'] || (int) $row['attempts'] >= self::CODE_ATTEMPTS) {
            throw new HttpException(422, 'This code has expired. Tap "Resend code" to get a new one.', ['code' => 'Expired']);
        }
        if (strlen($code) !== 6 || !password_verify($code, $row['code_hash'])) {
            EmailCode::addAttempt($uid);
            $left = self::CODE_ATTEMPTS - (int) $row['attempts'] - 1;
            throw new HttpException(422, $left > 0 ? "Wrong code. $left tries left." : 'Too many wrong tries. Request a new code.', ['code' => 'Wrong code']);
        }
        User::markEmailVerified($uid);
        EmailCode::delete($uid);
        Http::json(['user' => ProfileController::loadOwn($uid)]);
    }

    public static function verifyEmail(): void
    {
        $token = (string) (Http::body()['token'] ?? '');
        RateLimiter::hit('login', 'verify-ip:' . Http::clientIp());
        $uid = Tokens::consume($token, 'verify_email');
        if ($uid === null) {
            throw new HttpException(422, 'This verification link is invalid or has expired. Request a new one in Settings.');
        }
        User::markEmailVerified($uid);
        Http::json(['ok' => true]);
    }

    // ---------------- Forgot / reset password ----------------

    /** Always answers the same way, so it can't be used to discover which emails are registered. */
    public static function forgotPassword(): void
    {
        $email = strtolower(trim((string) (Http::body()['email'] ?? '')));
        RateLimiter::hit('email', 'forgot-ip:' . Http::clientIp());

        if (filter_var($email, FILTER_VALIDATE_EMAIL)) {
            $memberId = User::findActiveMemberIdByEmail($email);
            if ($memberId !== null) {
                try {
                    RateLimiter::hit('email', 'forgot:' . $email);
                    $token = Tokens::create($memberId, 'reset_password', 3600);
                    $link  = APP_CONFIG['app_url'] . '/reset-password?token=' . $token;
                    Mailer::send($email, 'Reset your password',
                        "Someone asked to reset the password for your Amour account.\n\n" .
                        "The link is valid for 1 hour and can be used once.\n\n" .
                        "If this wasn't you, ignore this email - your password will not change.",
                        $link, 'Choose a new password');
                } catch (HttpException) {
                    // per-email limit reached: stay silent (same response as unknown email)
                }
            }
        }
        Http::json(['ok' => true, 'message' => 'If an account exists for that email, a reset link has been sent.']);
    }

    public static function resetPassword(): void
    {
        RateLimiter::hit('login', 'reset-ip:' . Http::clientIp());
        $body = Http::body();
        $in = (new Validator($body))->password('password')->validate();
        $uid = Tokens::consume((string) ($body['token'] ?? ''), 'reset_password');
        if ($uid === null) {
            throw new HttpException(422, 'This reset link is invalid or has expired. Please request a new one.');
        }
        User::changePassword($uid, $in['password'], alsoVerifyEmail: true);   // they proved they own the inbox
        Tokens::invalidateAll($uid, 'reset_password');
        Http::json(['ok' => true]);
    }

    public static function login(): void
    {
        $body = Http::body();
        $email = is_string($body['email'] ?? null) ? strtolower(trim($body['email'])) : '';
        $pass  = is_string($body['password'] ?? null) ? $body['password'] : '';

        // Limit WRONG passwords by IP and by account, so neither can be brute-forced.
        // Successful logins are not counted, so logging in often never locks you out.
        RateLimiter::check('login', 'ip:' . Http::clientIp());
        RateLimiter::check('login', 'email:' . $email);

        // Admin accounts cannot log in through the member login (they use /admin/login).
        $user = User::findMemberForLogin($email);

        // Always run password_verify so response time doesn't reveal whether the email exists.
        $hash = $user['password_hash'] ?? '$2y$10$BOQrL8vfpbhEml3P5lcUhuRWYFwlSWI.l7XXYjM.aYGQ64inSMTcS';
        $ok = password_verify($pass, $hash);

        // Right password but blocked: say why (only the owner, who knows the password, sees this)
        if ($user && $ok && !(int) $user['is_active']) {
            $why = $user['suspended_reason'] === 'Abusive language in chat'
                ? 'because a chat message contained abusive language' : 'by our safety team';
            throw new HttpException(403, "This account has been blocked $why. If you think this is a mistake, please contact support.");
        }
        if (!$user || !$ok) {
            RateLimiter::record('login', 'ip:' . Http::clientIp());
            RateLimiter::record('login', 'email:' . $email);
            throw new HttpException(401, 'Invalid email or password');   // generic message
        }

        if (password_needs_rehash($user['password_hash'], PASSWORD_DEFAULT)) {
            User::rehash((int) $user['id'], $pass);
        }
        RateLimiter::clear('login', 'email:' . $email);
        User::touchLogin((int) $user['id']);

        Auth::login((int) $user['id']);
        Http::json(['user' => ProfileController::loadOwn((int) $user['id'])]);
    }

    public static function logout(): void
    {
        Auth::logout();
        Http::json(['ok' => true]);
    }

    public static function me(): void
    {
        $id = Auth::id();
        Http::json(['user' => $id ? ProfileController::loadOwn($id) : null]);
    }

    public static function changePassword(): void
    {
        $uid = Auth::require();
        RateLimiter::hit('login', 'pwchange:' . $uid);
        $body = Http::body();
        $in = (new Validator($body))->password('new_password')->validate();

        if (!password_verify((string) ($body['current_password'] ?? ''), (string) User::passwordHash($uid))) {
            throw new HttpException(422, 'Current password is incorrect', ['current_password' => 'Incorrect password']);
        }
        User::changePassword($uid, $in['new_password']);
        Auth::login($uid);  // new session id; other devices are logged out
        Http::json(['ok' => true]);
    }

    public static function deleteAccount(): void
    {
        $uid = Auth::require();
        $body = Http::body();
        if (!password_verify((string) ($body['password'] ?? ''), (string) User::passwordHash($uid))) {
            throw new HttpException(422, 'Password is incorrect', ['password' => 'Incorrect password']);
        }
        PhotoController::deleteFilesOf($uid);
        VoiceController::deleteFileOf($uid);
        VerificationController::deleteFilesFor($uid);
        MatchController::deleteMediaOf($uid);
        User::delete($uid);   // cascades to all user data
        Auth::logout();
        Http::json(['ok' => true]);
    }
}

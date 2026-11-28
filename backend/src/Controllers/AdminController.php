<?php
declare(strict_types=1);

namespace App\Controllers;

use App\{Auth, Http, HttpException, RateLimiter, Validator};
use App\Models\{AdminAction, Matches, Message, MessageFlag, Photo, Profile, Report, Setting, Stats, Swipe, User};

/**
 * Admin panel API. Every endpoint (except login) calls Auth::requireAdmin(),
 * which re-checks role = 'admin' in the database on every request.
 * Every change an admin makes is written to the admin_actions audit log.
 */
final class AdminController
{
    // ---------------- Auth ----------------

    public static function login(): void
    {
        $body  = Http::body();
        $email = is_string($body['email'] ?? null) ? strtolower(trim($body['email'])) : '';
        $pass  = is_string($body['password'] ?? null) ? $body['password'] : '';

        // Stricter than member login: shares the IP bucket and has its own per-email bucket.
        // Only wrong passwords are counted.
        RateLimiter::check('login', 'ip:' . Http::clientIp());
        RateLimiter::check('admin_login', 'email:' . $email);

        $admin = User::findAdminForLogin($email);
        $hash = $admin['password_hash'] ?? '$2y$10$BOQrL8vfpbhEml3P5lcUhuRWYFwlSWI.l7XXYjM.aYGQ64inSMTcS';
        $ok = password_verify($pass, $hash);

        if (!$admin || !$ok) {
            RateLimiter::record('login', 'ip:' . Http::clientIp());
            RateLimiter::record('admin_login', 'email:' . $email);
            error_log('Failed admin login from ' . Http::clientIp());
            throw new HttpException(401, 'Invalid email or password');
        }
        $adminId = (int) $admin['id'];
        if (password_needs_rehash($admin['password_hash'], PASSWORD_DEFAULT)) {
            User::rehash($adminId, $pass);
        }
        RateLimiter::clear('admin_login', 'email:' . $email);
        User::touchLogin($adminId);

        Auth::loginAdmin($adminId);
        self::audit($adminId, 'login', 'admin', $adminId);
        Http::json(['admin' => ['id' => $adminId, 'email' => $admin['email']]]);
    }

    public static function logout(): void
    {
        Auth::logoutAdmin();
        Http::json(['ok' => true]);
    }

    public static function me(): void
    {
        $id = Auth::adminId();
        $row = $id ? User::findActiveAdmin($id) : null;
        Http::json(['admin' => $row ? ['id' => (int) $row['id'], 'email' => $row['email']] : null]);
    }

    // ---------------- Dashboard ----------------

    public static function stats(): void
    {
        Auth::requireAdmin();
        Http::json([
            'stats'          => Stats::overview(),
            'swipes'         => Stats::swipes(),
            'daily'          => Stats::daily(14),
            'funnel'         => Stats::funnel(),
            'safety'         => Stats::safety(),
            'recent_actions' => AdminAction::recent(5),
        ]);
    }

    // ---------------- Settings ----------------

    public static function settings(): void
    {
        Auth::requireAdmin();
        Http::json(['settings' => Setting::all()]);
    }

    public static function updateSettings(): void
    {
        $adminId = Auth::requireAdmin();
        $body = Http::body();
        $v = new Validator($body);
        foreach (Setting::EDITABLE as $name => [, $min, $max]) {
            if (array_key_exists($name, $body)) $v->int($name, $min, $max);
        }
        foreach ($v->validate() as $name => $value) {
            $old = Setting::int($name);
            if ($old === $value) continue;
            Setting::set($name, $value, $adminId);
            self::audit($adminId, 'update_setting', 'setting', 0, "$name: $old → $value");
        }
        Http::json(['settings' => Setting::all()]);
    }

    // ---------------- Users ----------------

    public static function users(): void
    {
        Auth::requireAdmin();
        $q      = is_string($_GET['q'] ?? null) ? mb_substr(trim($_GET['q']), 0, 100) : '';
        $status = in_array($_GET['status'] ?? '', ['active', 'suspended'], true) ? $_GET['status'] : '';
        $page   = max(1, min(10000, (int) ($_GET['page'] ?? 1)));
        $per    = 20;

        ['total' => $total, 'rows' => $rows] = User::adminSearch($q, $status, $page, $per);

        Http::json([
            'users' => array_map(fn($r) => [
                'id'            => (int) $r['id'],
                'email'         => $r['email'],
                'display_name'  => $r['display_name'],
                'gender'        => $r['gender'],
                'city'          => $r['city'],
                'age'           => $r['birth_date'] ? ProfileController::age($r['birth_date']) : null,
                'is_active'     => (bool) $r['is_active'],
                'is_verified'   => (bool) $r['is_verified'],
                'created_at'    => $r['created_at'],
                'last_login_at' => $r['last_login_at'],
                'report_count'  => (int) $r['report_count'],
            ], $rows),
            'total' => $total,
            'page'  => $page,
            'pages' => max(1, (int) ceil($total / $per)),
        ]);
    }

    public static function user(int $id): void
    {
        Auth::requireAdmin();
        $u = User::adminFind($id);
        if (!$u) throw new HttpException(404, 'User not found');

        $profile = Profile::adminRow($id);
        if ($profile) $profile['age'] = $profile['birth_date'] ? ProfileController::age($profile['birth_date']) : null;

        Http::json([
            'user' => [
                'id' => (int) $u['id'], 'email' => $u['email'], 'is_active' => (bool) $u['is_active'],
                'is_verified' => (bool) $u['is_verified'], 'email_verified' => $u['email_verified_at'] !== null,
                'created_at' => $u['created_at'], 'last_login_at' => $u['last_login_at'],
            ],
            'profile'  => $profile,
            'photos'   => PhotoController::listFor($id),
            'activity' => [
                'sent'             => Swipe::countsFor($id, 'swiper_id'),
                'received'         => Swipe::countsFor($id, 'target_id'),
                'matches_active'   => Matches::activeCountFor($id),
                'superlikes_today' => Swipe::superlikesUsedToday($id),
                'last_active_at'   => $u['last_active_at'],
            ],
            'counts' => [
                'matches'       => Matches::countFor($id),
                'reports_made'  => Report::countMadeBy($id),
                'messages_sent' => Message::sentCount($id),
            ],
            'reports_against' => Report::against($id),
        ]);
    }

    /** Suspend or re-activate a member. Suspended members are logged out on their next request. */
    public static function setStatus(int $id): void
    {
        $adminId = Auth::requireAdmin();
        $in = (new Validator(Http::body()))->enum('status', ['active', 'suspended'])->validate();
        if (!User::memberExists($id)) {
            throw new HttpException(404, 'User not found');   // admins cannot be changed from here
        }
        if ($in['status'] === 'active') {
            User::activate($id);
        } else {
            User::suspend($id, 'Suspended by admin');
        }
        self::audit($adminId, $in['status'] === 'active' ? 'activate_user' : 'suspend_user', 'user', $id);
        Http::json(['ok' => true]);
    }

    /** Give or remove the "verified" badge (after checking the person's photos are real). */
    public static function setVerified(int $id): void
    {
        $adminId = Auth::requireAdmin();
        $verified = Http::body()['verified'] ?? null;
        if (!is_bool($verified)) throw new HttpException(422, 'verified must be true or false');
        if (!User::memberExists($id)) {
            throw new HttpException(404, 'User not found');
        }
        User::setVerified($id, $verified);
        self::audit($adminId, $verified ? 'verify_user' : 'unverify_user', 'user', $id);
        Http::json(['ok' => true]);
    }

    /** Permanently delete a member and all their data/photos. */
    public static function deleteUser(int $id): void
    {
        $adminId = Auth::requireAdmin();
        $email = User::memberEmail($id);
        if ($email === null) throw new HttpException(404, 'User not found');

        PhotoController::deleteFilesOf($id);
        VoiceController::deleteFileOf($id);
        VerificationController::deleteFilesFor($id);
        MatchController::deleteMediaOf($id);
        User::delete($id);
        self::audit($adminId, 'delete_user', 'user', $id, $email);
        Http::json(['ok' => true]);
    }

    /** Remove an inappropriate photo. */
    public static function deletePhoto(int $photoId): void
    {
        $adminId = Auth::requireAdmin();
        $p = Photo::find($photoId);
        if (!$p) throw new HttpException(404, 'Photo not found');

        Photo::delete($photoId);
        PhotoController::deleteFile($p['file_name']);
        if ((int) $p['is_primary']) {
            Photo::promoteFirst((int) $p['user_id']);
        }
        self::audit($adminId, 'delete_photo', 'user', (int) $p['user_id'], 'photo #' . $photoId);
        Http::json(['ok' => true]);
    }

    // ---------------- Reports ----------------

    public static function reports(): void
    {
        Auth::requireAdmin();
        $status = in_array($_GET['status'] ?? 'open', ['open', 'reviewed', 'closed', 'all'], true) ? ($_GET['status'] ?? 'open') : 'open';
        Http::json(['reports' => array_map(fn($r) => [
            'id'              => (int) $r['id'],
            'reason'          => $r['reason'],
            'details'         => $r['details'],
            'status'          => $r['status'],
            'created_at'      => $r['created_at'],
            'reporter_id'     => (int) $r['reporter_id'],
            'reporter_name'   => $r['reporter_name'],
            'reported_id'     => (int) $r['reported_id'],
            'reported_name'   => $r['reported_name'],
            'reported_active' => (bool) $r['reported_active'],
            'total_against'   => (int) $r['total_against'],
        ], Report::adminList($status))]);
    }

    public static function updateReport(int $id): void
    {
        $adminId = Auth::requireAdmin();
        $in = (new Validator(Http::body()))->enum('status', Report::STATUSES)->validate();
        if (!Report::exists($id)) throw new HttpException(404, 'Report not found');
        Report::setStatus($id, $in['status']);
        self::audit($adminId, 'report_' . $in['status'], 'report', $id);
        Http::json(['ok' => true]);
    }

    // ---------------- Flagged messages (scam filter) ----------------

    public static function flags(): void
    {
        Auth::requireAdmin();
        $status = ($_GET['status'] ?? 'open') === 'reviewed' ? 'reviewed' : 'open';
        Http::json(['flags' => array_map(fn($r) => [
            'id'             => (int) $r['id'],
            'reason'         => $r['reason'],
            'matched'        => $r['matched'],
            'status'         => $r['status'],
            'created_at'     => $r['created_at'],
            'body'           => $r['body'],
            'sender_id'      => (int) $r['sender_id'],
            'sender_name'    => $r['sender_name'],
            'sender_active'  => (bool) $r['sender_active'],
            'sender_total'   => (int) $r['sender_total'],
            'recipient_id'   => (int) $r['recipient_id'],
            'recipient_name' => $r['recipient_name'],
        ], MessageFlag::adminList($status))]);
    }

    public static function reviewFlag(int $id): void
    {
        $adminId = Auth::requireAdmin();
        if (!MessageFlag::exists($id)) throw new HttpException(404, 'Not found');
        MessageFlag::markReviewed($id);
        self::audit($adminId, 'review_flag', 'message_flag', $id);
        Http::json(['ok' => true]);
    }

    // ---------------- Audit log ----------------

    public static function audit(int $adminId, string $action, string $type, int $targetId, ?string $details = null): void
    {
        AdminAction::log($adminId, $action, $type, $targetId, $details, Http::clientIp());
    }
}

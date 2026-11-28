<?php
declare(strict_types=1);

namespace App\Controllers;

use App\{Auth, Http, HttpException, ImageUpload, Mailer, RateLimiter};
use App\Models\{Photo, User, Verification};

/**
 * Selfie verification:
 *  1. member gets a random pose ("peace sign next to your face")
 *  2. uploads a selfie doing that pose (proves it's a live, real person)
 *  3. admin compares selfie + pose with the profile photos -> approve / reject
 *  4. selfie file is deleted right after the review (privacy)
 */
final class VerificationController
{
    public const POSES = [
        'peace'     => ['emoji' => '✌️', 'text' => 'Make a peace sign next to your face'],
        'thumbs_up' => ['emoji' => '👍', 'text' => 'Give a thumbs-up next to your face'],
        'head'      => ['emoji' => '🙆', 'text' => 'Put one hand on top of your head'],
        'ear'       => ['emoji' => '👂', 'text' => 'Point at your ear with one finger'],
        'chin'      => ['emoji' => '🤔', 'text' => 'Touch your chin with your hand'],
        'wave'      => ['emoji' => '👋', 'text' => 'Wave at the camera with an open hand'],
    ];

    /** Current verification state + the pose to perform. */
    public static function status(): void
    {
        $uid = Auth::require();
        $verified = User::isVerified($uid);
        $last = Verification::latest($uid);

        $status = $verified ? 'approved' : ($last['status'] ?? 'none');
        $pose = null;
        if (!$verified && $status !== 'pending') {
            // Pose is fixed per attempt (stored in the session) so it can't be swapped after taking a photo
            if (!isset($_SESSION['verify_pose']) || !isset(self::POSES[$_SESSION['verify_pose']])) {
                $_SESSION['verify_pose'] = array_rand(self::POSES);
            }
            $pose = ['code' => $_SESSION['verify_pose']] + self::POSES[$_SESSION['verify_pose']];
        }
        Http::json([
            'status'        => $status,                 // none | pending | approved | rejected
            'reject_reason' => $status === 'rejected' ? $last['reject_reason'] : null,
            'pose'          => $pose,
            'has_photos'    => Photo::hasAny($uid),
        ]);
    }

    public static function submit(): void
    {
        $uid = Auth::require();
        RateLimiter::hit('upload', 'verify:' . $uid);

        if (User::isVerified($uid)) {
            throw new HttpException(409, 'Your profile is already verified');
        }
        if (Verification::hasPending($uid)) {
            throw new HttpException(409, 'Your selfie is already waiting for review');
        }
        if (!Photo::hasAny($uid)) {
            throw new HttpException(422, 'Add at least one profile photo first, so we can compare it with your selfie');
        }
        $pose = $_SESSION['verify_pose'] ?? null;
        if (!is_string($pose) || !isset(self::POSES[$pose])) {
            throw new HttpException(422, 'Please reload the page to get your pose');
        }

        $file = ImageUpload::fromRequest('selfie', 1200);
        Verification::create($uid, $pose, $file);
        unset($_SESSION['verify_pose']);
        Http::json(['status' => 'pending'], 201);
    }

    /** Selfie image: only the owner (while pending) and admins. */
    public static function selfie(int $id): void
    {
        $r = Verification::find($id);
        if (!$r) throw new HttpException(404, 'Not found');
        if (Auth::adminId() !== null) {
            Auth::requireAdmin();
        } elseif ((int) $r['user_id'] !== Auth::require()) {
            throw new HttpException(404, 'Not found');
        }
        ImageUpload::output($r['file_name']);
    }

    // ---------------- Admin ----------------

    public static function adminList(): void
    {
        Auth::requireAdmin();
        $status = in_array($_GET['status'] ?? 'pending', ['pending', 'approved', 'rejected'], true) ? ($_GET['status'] ?? 'pending') : 'pending';
        $rows = Verification::adminList($status);
        Http::json(['requests' => array_map(fn($r) => [
            'id'            => (int) $r['id'],
            'user_id'       => (int) $r['user_id'],
            'display_name'  => $r['display_name'],
            'age'           => ProfileController::age($r['birth_date']),
            'gender'        => $r['gender'],
            'city'          => $r['city'],
            'pose'          => ['code' => $r['pose']] + (self::POSES[$r['pose']] ?? ['emoji' => '', 'text' => $r['pose']]),
            'status'        => $r['status'],
            'reject_reason' => $r['reject_reason'],
            'created_at'    => $r['created_at'],
            'reviewed_at'   => $r['reviewed_at'],
            'selfie_url'    => $r['status'] === 'pending' ? 'api/verification/selfie/' . (int) $r['id'] : null,
            'photos'        => PhotoController::listFor((int) $r['user_id']),
        ], $rows)]);
    }

    public static function adminReview(int $id): void
    {
        $adminId = Auth::requireAdmin();
        $b = Http::body();
        $decision = $b['decision'] ?? '';
        $reason = trim((string) ($b['reason'] ?? ''));
        if (!in_array($decision, ['approve', 'reject'], true)) {
            throw new HttpException(422, 'decision must be approve or reject');
        }
        if ($decision === 'reject' && ($reason === '' || mb_strlen($reason) > 200)) {
            throw new HttpException(422, 'Please give a short reason (max 200 characters)', ['reason' => 'Required']);
        }
        $r = Verification::findPending($id);
        if (!$r) throw new HttpException(404, 'Request not found or already reviewed');

        $approved = $decision === 'approve';
        Verification::review($id, $approved, $reason, $adminId);
        if ($approved) {
            User::setVerified((int) $r['user_id'], true);
        }
        ImageUpload::delete($r['file_name']);          // selfie no longer needed
        AdminController::audit($adminId, $approved ? 'approve_verification' : 'reject_verification', 'user', (int) $r['user_id'],
            $approved ? null : $reason);

        $u = User::emailInfo((int) $r['user_id']);
        if ($u && $u['email_verified_at'] !== null) {
            $approved
                ? Mailer::send($u['email'], 'Your profile is verified ✔',
                    "Great news - your selfie matched your photos and your profile now shows the blue verified badge.\n\nVerified profiles get more matches.",
                    APP_CONFIG['app_url'] . '/discover', 'Start discovering')
                : Mailer::send($u['email'], 'Verification not approved',
                    "We couldn't verify your selfie this time.\n\nReason: $reason\n\nYou can try again from Settings.",
                    APP_CONFIG['app_url'] . '/settings', 'Try again');
        }
        Http::json(['ok' => true]);
    }

    /** Remove selfie files when an account is deleted. */
    public static function deleteFilesFor(int $uid): void
    {
        foreach (Verification::fileNames($uid) as $name) {
            ImageUpload::delete($name);
        }
    }
}

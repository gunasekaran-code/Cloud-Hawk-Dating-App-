<?php
declare(strict_types=1);

namespace App\Models;

use App\Db;

/** Table `verification_requests`: selfie verification (pose selfie → admin review). */
final class Verification
{
    public const STATUSES = ['pending', 'approved', 'rejected'];

    /** Newest request of a member: status, reject_reason, created_at. */
    public static function latest(int $uid): ?array
    {
        return Db::one('SELECT status, reject_reason, created_at FROM verification_requests WHERE user_id = ? ORDER BY id DESC LIMIT 1', [$uid]);
    }

    public static function hasPending(int $uid): bool
    {
        return (bool) Db::one("SELECT 1 FROM verification_requests WHERE user_id = ? AND status = 'pending'", [$uid]);
    }

    public static function create(int $uid, string $pose, string $file): void
    {
        Db::run('INSERT INTO verification_requests (user_id, pose, file_name) VALUES (?, ?, ?)', [$uid, $pose, $file]);
    }

    public static function find(int $id): ?array
    {
        return Db::one('SELECT user_id, file_name FROM verification_requests WHERE id = ?', [$id]);
    }

    public static function findPending(int $id): ?array
    {
        return Db::one("SELECT user_id, file_name FROM verification_requests WHERE id = ? AND status = 'pending'", [$id]);
    }

    public static function review(int $id, bool $approved, ?string $reason, int $adminId): void
    {
        Db::run(
            'UPDATE verification_requests SET status = ?, reject_reason = ?, reviewed_by = ?, reviewed_at = NOW() WHERE id = ?',
            [$approved ? 'approved' : 'rejected', $approved ? null : $reason, $adminId, $id]
        );
    }

    /** Admin queue: pending oldest first, the others newest first. */
    public static function adminList(string $status): array
    {
        return Db::all(
            'SELECT v.id, v.user_id, v.pose, v.status, v.reject_reason, v.created_at, v.reviewed_at,
                    p.display_name, p.birth_date, p.gender, p.city
               FROM verification_requests v JOIN profiles p ON p.user_id = v.user_id
              WHERE v.status = ? ORDER BY v.id ' . ($status === 'pending' ? 'ASC' : 'DESC') . ' LIMIT 100',
            [$status]
        );
    }

    /** Selfie file names of a member (to delete them with the account). */
    public static function fileNames(int $uid): array
    {
        return array_column(Db::all('SELECT file_name FROM verification_requests WHERE user_id = ?', [$uid]), 'file_name');
    }
}

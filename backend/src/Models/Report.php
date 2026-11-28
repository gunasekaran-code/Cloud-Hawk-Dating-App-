<?php
declare(strict_types=1);

namespace App\Models;

use App\Db;

/** Table `reports`: a member reporting another member to the safety team. */
final class Report
{
    public const STATUSES = ['open', 'reviewed', 'closed'];

    public static function create(int $reporter, int $reported, string $reason, ?string $details): void
    {
        Db::run('INSERT INTO reports (reporter_id, reported_id, reason, details) VALUES (?, ?, ?, ?)',
            [$reporter, $reported, $reason, $details]);
    }

    public static function exists(int $id): bool
    {
        return (bool) Db::one('SELECT 1 FROM reports WHERE id = ?', [$id]);
    }

    public static function setStatus(int $id, string $status): void
    {
        Db::run('UPDATE reports SET status = ? WHERE id = ?', [$status, $id]);
    }

    /** Admin list; $status = open | reviewed | closed | all. */
    public static function adminList(string $status): array
    {
        $sql = "SELECT r.id, r.reason, r.details, r.status, r.created_at,
                       r.reporter_id, rp.display_name AS reporter_name,
                       r.reported_id, dp.display_name AS reported_name, du.is_active AS reported_active,
                       (SELECT COUNT(*) FROM reports x WHERE x.reported_id = r.reported_id) AS total_against
                  FROM reports r
                  LEFT JOIN profiles rp ON rp.user_id = r.reporter_id
                  LEFT JOIN profiles dp ON dp.user_id = r.reported_id
                  LEFT JOIN users du ON du.id = r.reported_id";
        return $status === 'all'
            ? Db::all("$sql ORDER BY r.id DESC LIMIT 200")
            : Db::all("$sql WHERE r.status = ? ORDER BY r.id DESC LIMIT 200", [$status]);
    }

    /** Reports against one member (member details page). */
    public static function against(int $uid): array
    {
        return Db::all(
            'SELECT r.id, r.reason, r.details, r.status, r.created_at, p.display_name AS reporter_name
               FROM reports r LEFT JOIN profiles p ON p.user_id = r.reporter_id
              WHERE r.reported_id = ? ORDER BY r.id DESC LIMIT 50',
            [$uid]
        );
    }

    public static function countMadeBy(int $uid): int
    {
        return (int) Db::one('SELECT COUNT(*) c FROM reports WHERE reporter_id = ?', [$uid])['c'];
    }

    public static function exportFor(int $uid): array
    {
        return Db::all('SELECT reported_id, reason, details, status, created_at FROM reports WHERE reporter_id = ?', [$uid]);
    }
}

<?php
declare(strict_types=1);

namespace App\Models;

use App\Db;

/** Table `blocks`: who blocked whom. A block hides both people from each other everywhere. */
final class Block
{
    public static function add(int $blocker, int $blocked): void
    {
        Db::run('INSERT IGNORE INTO blocks (blocker_id, blocked_id) VALUES (?, ?)', [$blocker, $blocked]);
    }

    public static function remove(int $blocker, int $blocked): void
    {
        Db::run('DELETE FROM blocks WHERE blocker_id = ? AND blocked_id = ?', [$blocker, $blocked]);
    }

    public static function eitherWay(int $a, int $b): bool
    {
        return (bool) Db::one(
            'SELECT 1 FROM blocks WHERE (blocker_id = ? AND blocked_id = ?) OR (blocker_id = ? AND blocked_id = ?)',
            [$a, $b, $b, $a]
        );
    }

    /** People I blocked, newest first: [id, display_name]. */
    public static function listBy(int $uid): array
    {
        return Db::all(
            'SELECT b.blocked_id AS id, p.display_name FROM blocks b JOIN profiles p ON p.user_id = b.blocked_id
              WHERE b.blocker_id = ? ORDER BY b.created_at DESC',
            [$uid]
        );
    }

    public static function exportFor(int $uid): array
    {
        return Db::all('SELECT blocked_id, created_at FROM blocks WHERE blocker_id = ?', [$uid]);
    }
}

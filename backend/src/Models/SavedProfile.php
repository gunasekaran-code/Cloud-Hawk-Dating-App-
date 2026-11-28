<?php
declare(strict_types=1);

namespace App\Models;

use App\Db;

/** Table `saved_profiles`: a member's private "save for later" list. The saved person is never told. */
final class SavedProfile
{
    public const MAX = 200;

    public static function add(int $uid, int $targetId): void
    {
        Db::run('INSERT IGNORE INTO saved_profiles (user_id, target_id) VALUES (?, ?)', [$uid, $targetId]);
    }

    public static function remove(int $uid, int $targetId): void
    {
        Db::run('DELETE FROM saved_profiles WHERE user_id = ? AND target_id = ?', [$uid, $targetId]);
    }

    public static function has(int $uid, int $targetId): bool
    {
        return (bool) Db::one('SELECT 1 FROM saved_profiles WHERE user_id = ? AND target_id = ?', [$uid, $targetId]);
    }

    public static function count(int $uid): int
    {
        return (int) Db::one('SELECT COUNT(*) c FROM saved_profiles WHERE user_id = ?', [$uid])['c'];
    }

    /** Saved people who are still active and not blocked either way, newest first. */
    public static function listFor(int $uid): array
    {
        return Db::all(
            'SELECT s.target_id, s.created_at
               FROM saved_profiles s
               JOIN users u ON u.id = s.target_id AND u.is_active = 1
              WHERE s.user_id = ?
                AND NOT EXISTS (SELECT 1 FROM blocks b WHERE (b.blocker_id = s.user_id AND b.blocked_id = s.target_id)
                                                        OR (b.blocker_id = s.target_id AND b.blocked_id = s.user_id))
              ORDER BY s.created_at DESC
              LIMIT ' . self::MAX,
            [$uid]
        );
    }

    public static function exportFor(int $uid): array
    {
        return Db::all('SELECT target_id, created_at FROM saved_profiles WHERE user_id = ?', [$uid]);
    }
}

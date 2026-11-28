<?php
declare(strict_types=1);

namespace App\Models;

use App\Db;

/**
 * Table `swipes`: one row per (swiper, target) with the latest decision:
 * like · superlike · pass (Discover ✕) · skip ("Pass" on the Likes page — hides them there, not in Discover).
 */
final class Swipe
{
    public static function superlikesUsedToday(int $uid): int
    {
        return (int) Db::one(
            "SELECT COUNT(*) AS c FROM swipes WHERE swiper_id = ? AND action = 'superlike' AND created_at >= CURDATE()",
            [$uid]
        )['c'];
    }

    /** My earlier decision about this person, or null. */
    public static function previous(int $uid, int $target): ?string
    {
        return Db::one('SELECT action FROM swipes WHERE swiper_id = ? AND target_id = ?', [$uid, $target])['action'] ?? null;
    }

    /** Insert or replace my decision (the time is reset to now). */
    public static function save(int $uid, int $target, string $action): void
    {
        Db::run(
            'INSERT INTO swipes (swiper_id, target_id, action) VALUES (?, ?, ?)
             ON DUPLICATE KEY UPDATE action = VALUES(action), created_at = NOW()',
            [$uid, $target, $action]
        );
    }

    /** Did $from like or super like $to? */
    public static function likes(int $from, int $to): bool
    {
        return (bool) Db::one("SELECT 1 FROM swipes WHERE swiper_id = ? AND target_id = ? AND action IN ('like','superlike')", [$from, $to]);
    }

    /** "See passed profiles again": forget my passes (likes are kept). Returns how many. */
    public static function forgetPasses(int $uid): int
    {
        return Db::run("DELETE FROM swipes WHERE swiper_id = ? AND action = 'pass'", [$uid])->rowCount();
    }

    /** My most recent decision, ignoring Likes-page skips. */
    public static function last(int $uid): ?array
    {
        return Db::one(
            "SELECT target_id, action FROM swipes WHERE swiper_id = ? AND action <> 'skip' ORDER BY created_at DESC, target_id DESC LIMIT 1",
            [$uid]
        );
    }

    public static function delete(int $uid, int $target): void
    {
        Db::run('DELETE FROM swipes WHERE swiper_id = ? AND target_id = ?', [$uid, $target]);
    }

    /** After unmatching: turn my like into a pass so we don't re-match instantly. */
    public static function turnIntoPass(int $uid, int $target): void
    {
        Db::run("UPDATE swipes SET action = 'pass' WHERE swiper_id = ? AND target_id = ?", [$uid, $target]);
    }

    /** "Likes you": people who (super) liked me that I haven't answered yet. */
    public static function likesYou(int $uid): array
    {
        return Db::all(
            "SELECT s.swiper_id, s.action, s.created_at
               FROM swipes s
               JOIN users u ON u.id = s.swiper_id AND u.is_active = 1
              WHERE s.target_id = ? AND s.action IN ('like','superlike')
                AND NOT EXISTS (SELECT 1 FROM swipes mine WHERE mine.swiper_id = ? AND mine.target_id = s.swiper_id)
                AND NOT EXISTS (SELECT 1 FROM blocks b WHERE (b.blocker_id = ? AND b.blocked_id = s.swiper_id)
                                                        OR (b.blocker_id = s.swiper_id AND b.blocked_id = ?))
              ORDER BY s.action = 'superlike' DESC, s.created_at DESC
              LIMIT 100",
            [$uid, $uid, $uid, $uid]
        );
    }

    /** Same people as likesYou(), only the number (navbar badge). */
    public static function likesYouCount(int $uid): int
    {
        return (int) Db::one(
            "SELECT COUNT(*) c FROM swipes s JOIN users u ON u.id = s.swiper_id AND u.is_active = 1
              WHERE s.target_id = ? AND s.action IN ('like','superlike')
                AND NOT EXISTS (SELECT 1 FROM swipes mine WHERE mine.swiper_id = ? AND mine.target_id = s.swiper_id)
                AND NOT EXISTS (SELECT 1 FROM blocks b WHERE (b.blocker_id = ? AND b.blocked_id = s.swiper_id)
                                                        OR (b.blocker_id = s.swiper_id AND b.blocked_id = ?))",
            [$uid, $uid, $uid, $uid]
        )['c'];
    }

    /** Counts per action. $column = 'swiper_id' (sent) or 'target_id' (received). */
    public static function countsFor(int $uid, string $column): array
    {
        if (!in_array($column, ['swiper_id', 'target_id'], true)) throw new \LogicException('bad column');
        $r = Db::one(
            "SELECT SUM(action = 'like') AS likes, SUM(action = 'superlike') AS superlikes,
                    SUM(action = 'pass') AS passes, SUM(action = 'skip') AS skips
               FROM swipes WHERE $column = ?", [$uid]);
        return array_map(fn($v) => (int) $v, $r);
    }

    /** Counts per action for everyone since a moment ($sinceSql is a trusted SQL expression). */
    public static function countsSince(string $sinceSql): array
    {
        $r = Db::one(
            "SELECT SUM(action = 'like') AS likes, SUM(action = 'superlike') AS superlikes,
                    SUM(action = 'pass') AS passes, SUM(action = 'skip') AS skips
               FROM swipes WHERE created_at >= $sinceSql"
        );
        return array_map(fn($v) => (int) $v, $r);
    }

    public static function exportFor(int $uid): array
    {
        return Db::all('SELECT target_id, action, created_at FROM swipes WHERE swiper_id = ?', [$uid]);
    }
}

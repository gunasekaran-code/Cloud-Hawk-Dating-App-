<?php
declare(strict_types=1);

namespace App\Models;

use App\Db;

/**
 * Table `matches`: two members who liked each other. user_a_id is always the smaller id.
 * (Named "Matches" because `match` is a reserved word in PHP.)
 */
final class Matches
{
    /** Ordered pair for the (user_a_id, user_b_id) columns. */
    public static function pair(int $x, int $y): array
    {
        return $x < $y ? [$x, $y] : [$y, $x];
    }

    /** Create the match (or re-activate an old one); returns its id. */
    public static function createOrActivate(int $x, int $y): int
    {
        [$a, $b] = self::pair($x, $y);
        Db::run('INSERT INTO matches (user_a_id, user_b_id) VALUES (?, ?) ON DUPLICATE KEY UPDATE is_active = 1', [$a, $b]);
        return (int) Db::one('SELECT id FROM matches WHERE user_a_id = ? AND user_b_id = ?', [$a, $b])['id'];
    }

    public static function deactivatePair(int $x, int $y): void
    {
        [$a, $b] = self::pair($x, $y);
        Db::run('UPDATE matches SET is_active = 0 WHERE user_a_id = ? AND user_b_id = ?', [$a, $b]);
    }

    public static function deactivate(int $matchId): void
    {
        Db::run('UPDATE matches SET is_active = 0 WHERE id = ?', [$matchId]);
    }

    /** The match row, only if $uid is one of the two people (prevents IDOR). */
    public static function findForMember(int $matchId, int $uid): ?array
    {
        return Db::one(
            'SELECT id, user_a_id, user_b_id, is_active FROM matches WHERE id = ? AND (user_a_id = ? OR user_b_id = ?)',
            [$matchId, $uid, $uid]
        );
    }

    /** My active matches with the last message and unread count, newest conversation first. */
    public static function listFor(int $uid): array
    {
        return Db::all(
            "SELECT m.id, m.created_at,
                    IF(m.user_a_id = ?, m.user_b_id, m.user_a_id) AS other_id,
                    (SELECT CASE WHEN body <> '' THEN body WHEN attachment_type = 'video' THEN '🎬 Video' WHEN attachment_type = 'image' THEN '📷 Photo' ELSE '' END
                       FROM messages WHERE match_id = m.id ORDER BY id DESC LIMIT 1) AS last_message,
                    (SELECT created_at FROM messages WHERE match_id = m.id ORDER BY id DESC LIMIT 1) AS last_at,
                    (SELECT COUNT(*) FROM messages WHERE match_id = m.id AND sender_id <> ? AND is_read = 0) AS unread
               FROM matches m
               JOIN users o ON o.id = IF(m.user_a_id = ?, m.user_b_id, m.user_a_id) AND o.is_active = 1
              WHERE m.is_active = 1 AND (m.user_a_id = ? OR m.user_b_id = ?)
              ORDER BY COALESCE(last_at, m.created_at) DESC",
            [$uid, $uid, $uid, $uid, $uid]
        );
    }

    /** All matches a member was ever in (any status). */
    public static function countFor(int $uid): int
    {
        return (int) Db::one('SELECT COUNT(*) c FROM matches WHERE user_a_id = ? OR user_b_id = ?', [$uid, $uid])['c'];
    }

    public static function activeCountFor(int $uid): int
    {
        return (int) Db::one('SELECT COUNT(*) c FROM matches WHERE is_active = 1 AND (user_a_id = ? OR user_b_id = ?)', [$uid, $uid])['c'];
    }

    public static function exportFor(int $uid): array
    {
        return Db::all(
            'SELECT id, IF(user_a_id = ?, user_b_id, user_a_id) AS other_user_id, is_active, created_at
               FROM matches WHERE user_a_id = ? OR user_b_id = ?', [$uid, $uid, $uid]);
    }
}

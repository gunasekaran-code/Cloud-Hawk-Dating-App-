<?php
declare(strict_types=1);

namespace App\Models;

use App\Db;

/**
 * Table `message_flags`: chat messages the safety filter flagged for admin review.
 * reason: money / link / contact (message delivered with a warning) or abuse
 * (message NOT delivered; the flag keeps the match id and an excerpt instead).
 */
final class MessageFlag
{
    public static function create(int $messageId, int $senderId, string $reason, string $matched): void
    {
        Db::run('INSERT INTO message_flags (message_id, sender_id, reason, matched) VALUES (?, ?, ?, ?)',
            [$messageId, $senderId, $reason, $matched]);
    }

    public static function createAbuse(int $matchId, int $senderId, string $word, string $excerpt): void
    {
        Db::run("INSERT INTO message_flags (message_id, match_id, sender_id, reason, matched, excerpt) VALUES (NULL, ?, ?, 'abuse', ?, ?)",
            [$matchId, $senderId, mb_substr($word, 0, 100), mb_substr($excerpt, 0, 300)]);
    }

    public static function exists(int $id): bool
    {
        return (bool) Db::one('SELECT 1 FROM message_flags WHERE id = ?', [$id]);
    }

    public static function markReviewed(int $id): void
    {
        Db::run("UPDATE message_flags SET status = 'reviewed' WHERE id = ?", [$id]);
    }

    /** Admin list; $status = open | reviewed. */
    public static function adminList(string $status): array
    {
        return Db::all(
            "SELECT f.id, f.reason, f.matched, f.status, f.created_at, f.sender_id,
                    sp.display_name AS sender_name, su.is_active AS sender_active,
                    COALESCE(m.body, f.excerpt) AS body, COALESCE(m.match_id, f.match_id) AS match_id,
                    IF(x.user_a_id = f.sender_id, x.user_b_id, x.user_a_id) AS recipient_id,
                    rp.display_name AS recipient_name,
                    (SELECT COUNT(*) FROM message_flags f2 WHERE f2.sender_id = f.sender_id) AS sender_total
               FROM message_flags f
               LEFT JOIN messages m ON m.id = f.message_id
               JOIN matches x ON x.id = COALESCE(m.match_id, f.match_id)
               LEFT JOIN profiles sp ON sp.user_id = f.sender_id
               LEFT JOIN users su ON su.id = f.sender_id
               LEFT JOIN profiles rp ON rp.user_id = IF(x.user_a_id = f.sender_id, x.user_b_id, x.user_a_id)
              WHERE f.status = ?
              ORDER BY f.id DESC LIMIT 200",
            [$status]
        );
    }
}

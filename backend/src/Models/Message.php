<?php
declare(strict_types=1);

namespace App\Models;

use App\Db;

/** Tables `messages` (chat) and `chat_typing` ("is typing…" pings). */
final class Message
{
    private const COLS = 'id, match_id, sender_id, body, flag, attachment_type, created_at';

    /** Messages of a match after $afterId, oldest first. */
    public static function after(int $matchId, int $afterId): array
    {
        return Db::all(
            'SELECT ' . self::COLS . ' FROM messages WHERE match_id = ? AND id > ? ORDER BY id ASC LIMIT 200',
            [$matchId, $afterId]
        );
    }

    public static function find(int $id): ?array
    {
        return Db::one('SELECT ' . self::COLS . ' FROM messages WHERE id = ?', [$id]);
    }

    /** Id of my newest message the other person has read (0 = none). */
    public static function lastReadOfMine(int $matchId, int $uid): int
    {
        return (int) (Db::one('SELECT MAX(id) AS id FROM messages WHERE match_id = ? AND sender_id = ? AND is_read = 1',
            [$matchId, $uid])['id'] ?? 0);
    }

    /** Mark the other person's messages as read. */
    public static function markReadFor(int $matchId, int $uid): void
    {
        Db::run('UPDATE messages SET is_read = 1 WHERE match_id = ? AND sender_id <> ? AND is_read = 0', [$matchId, $uid]);
    }

    public static function countInMatch(int $matchId): int
    {
        return (int) Db::one('SELECT COUNT(*) c FROM messages WHERE match_id = ?', [$matchId])['c'];
    }

    /** Text message; returns the new id. */
    public static function create(int $matchId, int $uid, string $body, ?string $flag): int
    {
        Db::run('INSERT INTO messages (match_id, sender_id, body, flag) VALUES (?, ?, ?, ?)', [$matchId, $uid, $body, $flag]);
        return (int) Db::pdo()->lastInsertId();
    }

    /** Photo/video message; returns the new id. */
    public static function createMedia(int $matchId, int $uid, string $caption, string $type, string $file, string $mime): int
    {
        Db::run('INSERT INTO messages (match_id, sender_id, body, attachment_type, attachment_file, attachment_mime) VALUES (?, ?, ?, ?, ?, ?)',
            [$matchId, $uid, $caption, $type, $file, $mime]);
        return (int) Db::pdo()->lastInsertId();
    }

    public static function attachment(int $messageId, int $matchId): ?array
    {
        return Db::one('SELECT attachment_file, attachment_mime FROM messages WHERE id = ? AND match_id = ? AND attachment_file IS NOT NULL',
            [$messageId, $matchId]);
    }

    /** Files of every photo/video in any match of this member (both people's messages). */
    public static function attachmentFilesOf(int $uid): array
    {
        return array_column(Db::all('SELECT m.attachment_file FROM messages m JOIN matches x ON x.id = m.match_id
                           WHERE (x.user_a_id = ? OR x.user_b_id = ?) AND m.attachment_file IS NOT NULL', [$uid, $uid]), 'attachment_file');
    }

    /** Unread messages in my active matches (navbar badge). */
    public static function unreadCount(int $uid): int
    {
        return (int) Db::one(
            'SELECT COUNT(*) c FROM messages m JOIN matches x ON x.id = m.match_id AND x.is_active = 1
              WHERE (x.user_a_id = ? OR x.user_b_id = ?) AND m.sender_id <> ? AND m.is_read = 0',
            [$uid, $uid, $uid]
        )['c'];
    }

    public static function sentCount(int $uid): int
    {
        return (int) Db::one('SELECT COUNT(*) c FROM messages WHERE sender_id = ?', [$uid])['c'];
    }

    public static function exportFor(int $uid): array
    {
        return Db::all(
            "SELECT m.match_id, IF(m.sender_id = ?, 'me', 'them') AS sender, m.body, m.created_at
               FROM messages m JOIN matches x ON x.id = m.match_id
              WHERE x.user_a_id = ? OR x.user_b_id = ? ORDER BY m.id", [$uid, $uid, $uid]);
    }

    // ---- typing indicator ----

    public static function isTyping(int $matchId, int $uid): bool
    {
        return (bool) Db::one(
            'SELECT 1 FROM chat_typing WHERE match_id = ? AND user_id = ? AND typed_at > NOW(3) - INTERVAL 4 SECOND',
            [$matchId, $uid]
        );
    }

    public static function touchTyping(int $matchId, int $uid): void
    {
        Db::run('INSERT INTO chat_typing (match_id, user_id, typed_at) VALUES (?, ?, NOW(3))
                 ON DUPLICATE KEY UPDATE typed_at = NOW(3)', [$matchId, $uid]);
    }

    public static function stopTyping(int $matchId, int $uid): void
    {
        Db::run('DELETE FROM chat_typing WHERE match_id = ? AND user_id = ?', [$matchId, $uid]);
    }

    public static function stopAllTyping(int $uid): void
    {
        Db::run('DELETE FROM chat_typing WHERE user_id = ?', [$uid]);
    }
}

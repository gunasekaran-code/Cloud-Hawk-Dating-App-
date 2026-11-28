<?php
declare(strict_types=1);

namespace App;

/**
 * One-time tokens for email verification and password reset.
 * Only a SHA-256 hash is stored, so a leaked database cannot be used to reset passwords.
 */
final class Tokens
{
    /** Mark every unused token of this type as used (e.g. all reset links after a password reset). */
    public static function invalidateAll(int $userId, string $type): void
    {
        Db::run('UPDATE user_tokens SET used_at = NOW() WHERE user_id = ? AND type = ? AND used_at IS NULL', [$userId, $type]);
    }

    public static function create(int $userId, string $type, int $ttlSeconds): string
    {
        // Invalidate older unused tokens of the same type
        self::invalidateAll($userId, $type);

        $token = bin2hex(random_bytes(32));
        Db::run(
            'INSERT INTO user_tokens (user_id, type, token_hash, expires_at) VALUES (?, ?, ?, NOW() + INTERVAL ? SECOND)',
            [$userId, $type, hash('sha256', $token), $ttlSeconds]
        );
        return $token;
    }

    /** Returns the user id and marks the token used, or null if invalid/expired/used. */
    public static function consume(string $token, string $type): ?int
    {
        if (!preg_match('/^[a-f0-9]{64}$/', $token)) {
            return null;
        }
        $row = Db::one(
            'SELECT id, user_id FROM user_tokens
              WHERE token_hash = ? AND type = ? AND used_at IS NULL AND expires_at > NOW()',
            [hash('sha256', $token), $type]
        );
        if (!$row) {
            return null;
        }
        // Atomic: only one request can win the token
        $st = Db::run('UPDATE user_tokens SET used_at = NOW() WHERE id = ? AND used_at IS NULL', [$row['id']]);
        return $st->rowCount() === 1 ? (int) $row['user_id'] : null;
    }
}

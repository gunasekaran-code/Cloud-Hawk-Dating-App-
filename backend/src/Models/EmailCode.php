<?php
declare(strict_types=1);

namespace App\Models;

use App\Db;

/** Table `email_codes`: the 6-digit sign-up code (only its hash is stored). One per member. */
final class EmailCode
{
    /** Store a new code, replacing any older one. */
    public static function put(int $uid, string $code, int $ttlSeconds): void
    {
        Db::run(
            'REPLACE INTO email_codes (user_id, code_hash, attempts, expires_at) VALUES (?, ?, 0, NOW() + INTERVAL ? SECOND)',
            [$uid, password_hash($code, PASSWORD_DEFAULT), $ttlSeconds]
        );
    }

    /** code_hash, attempts, valid (1 while not expired) — or null. */
    public static function find(int $uid): ?array
    {
        return Db::one('SELECT code_hash, attempts, expires_at > NOW() AS valid FROM email_codes WHERE user_id = ?', [$uid]);
    }

    public static function addAttempt(int $uid): void
    {
        Db::run('UPDATE email_codes SET attempts = attempts + 1 WHERE user_id = ?', [$uid]);
    }

    public static function delete(int $uid): void
    {
        Db::run('DELETE FROM email_codes WHERE user_id = ?', [$uid]);
    }
}

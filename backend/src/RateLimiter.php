<?php
declare(strict_types=1);

namespace App;

/**
 * Counts attempts per (type, key) inside a time window (config rate_limits: [max, seconds]).
 * Keys are hashed so raw emails/IPs are never stored.
 *
 *  hit()    = check + count in one go (uploads, messages, emails ...)
 *  check()  = only refuse when the limit is reached; record() = count one attempt.
 *             Used for logins, so only FAILED logins count (a correct password never locks you out).
 */
final class RateLimiter
{
    public static function hit(string $type, string $key): void
    {
        self::check($type, $key);
        self::record($type, $key);
    }

    /** Throws 429 (with how long to wait) once the limit is reached. */
    public static function check(string $type, string $key): void
    {
        [$max, $window] = APP_CONFIG['rate_limits'][$type];
        $r = Db::one(
            'SELECT COUNT(*) AS c, UNIX_TIMESTAMP(MIN(created_at)) AS oldest, UNIX_TIMESTAMP(NOW()) AS now
               FROM rate_limits WHERE bucket = ? AND created_at > (NOW() - INTERVAL ? SECOND)',
            [self::bucket($type, $key), $window]
        );
        if ((int) $r['c'] >= $max) {
            // The oldest attempt leaves the window first -> that's when one more try is allowed
            $wait = max(60, (int) $r['oldest'] + $window - (int) $r['now']);
            $mins = (int) ceil($wait / 60);
            header('Retry-After: ' . $wait);
            throw new HttpException(429, "Too many attempts. Please try again in $mins minute" . ($mins === 1 ? '' : 's') . '.');
        }
    }

    public static function record(string $type, string $key): void
    {
        Db::run('INSERT INTO rate_limits (bucket) VALUES (?)', [self::bucket($type, $key)]);
        if (random_int(1, 100) === 1) {   // occasional cleanup
            Db::run('DELETE FROM rate_limits WHERE created_at < (NOW() - INTERVAL 1 DAY)');
        }
    }

    public static function clear(string $type, string $key): void
    {
        Db::run('DELETE FROM rate_limits WHERE bucket = ?', [self::bucket($type, $key)]);
    }

    private static function bucket(string $type, string $key): string
    {
        return hash('sha256', $type . ':' . $key);
    }
}

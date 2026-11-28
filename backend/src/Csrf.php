<?php
declare(strict_types=1);

namespace App;

/**
 * Angular's HttpClient copies the XSRF-TOKEN cookie into the X-XSRF-TOKEN
 * header on every mutating request. We check it against the session token.
 */
final class Csrf
{
    public static function sendCookie(): void
    {
        setcookie('XSRF-TOKEN', $_SESSION['csrf'], [
            'expires'  => time() + (int) APP_CONFIG['session']['lifetime'],   // lives as long as the session cookie
            'path'     => '/',
            'secure'   => (bool) APP_CONFIG['session']['secure'],
            'httponly' => false,       // Angular must be able to read it
            'samesite' => 'Strict',
        ]);
    }

    public static function verify(): void
    {
        $method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
        if (in_array($method, ['GET', 'HEAD', 'OPTIONS'], true)) {
            return;
        }
        $header = $_SERVER['HTTP_X_XSRF_TOKEN'] ?? '';
        if (!is_string($header) || $header === '' || !hash_equals((string) ($_SESSION['csrf'] ?? ''), $header)) {
            throw new HttpException(403, 'Invalid or missing CSRF token. Refresh the page and try again.');
        }
    }

    public static function rotate(): void
    {
        $_SESSION['csrf'] = bin2hex(random_bytes(32));
        self::sendCookie();
    }
}

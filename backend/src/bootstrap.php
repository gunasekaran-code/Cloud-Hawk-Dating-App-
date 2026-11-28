<?php
declare(strict_types=1);

/**
 * Bootstraps every API request:
 *  - loads config, error handling, security headers, CORS
 *  - secure session cookie + CSRF token (Angular reads XSRF-TOKEN cookie)
 */

$config = require __DIR__ . '/../config/config.php';
define('APP_CONFIG', $config);
define('IS_PROD', $config['env'] === 'production');

spl_autoload_register(function (string $class): void {
    $class = ltrim($class, '\\');
    if (str_starts_with($class, 'App\\')) {
        $file = __DIR__ . '/' . str_replace('\\', '/', substr($class, 4)) . '.php';
        if (is_file($file)) {
            require $file;
        }
    }
});

use App\Http;

// ---------- Errors: never leak stack traces to the client ----------
ini_set('display_errors', '0');
ini_set('log_errors', '1');
ini_set('error_log', __DIR__ . '/../storage/logs/php-error.log');
error_reporting(E_ALL);

set_exception_handler(function (Throwable $e): void {
    if ($e instanceof App\HttpException) {
        Http::json(['error' => $e->getMessage(), 'fields' => $e->fields ?: null], $e->status);
    }
    error_log((string) $e);
    Http::json(['error' => IS_PROD ? 'Internal server error' : $e->getMessage()], 500);
});
set_error_handler(function (int $no, string $str, string $file, int $line): bool {
    if (!(error_reporting() & $no)) {
        return false;   // error was suppressed with @ (e.g. getimagesize on a bad file)
    }
    throw new ErrorException($str, 0, $no, $file, $line);
});

// ---------- Security headers ----------
header_remove('X-Powered-By');
header('X-Content-Type-Options: nosniff');
header('X-Frame-Options: DENY');
header('Referrer-Policy: no-referrer');
header("Content-Security-Policy: default-src 'none'; img-src 'self'; frame-ancestors 'none'");
header('Cross-Origin-Resource-Policy: same-origin');
header('Permissions-Policy: camera=(), microphone=(), geolocation=()');
header('Cache-Control: no-store');
if (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') {
    header('Strict-Transport-Security: max-age=31536000; includeSubDomains');
}

// ---------- CORS (strict allow-list, only if an Origin header is sent cross-origin) ----------
$origin = $_SERVER['HTTP_ORIGIN'] ?? '';
if ($origin !== '' && in_array($origin, $config['allowed_origins'], true)) {
    header('Access-Control-Allow-Origin: ' . $origin);
    header('Access-Control-Allow-Credentials: true');
    header('Access-Control-Allow-Headers: Content-Type, X-XSRF-TOKEN');
    header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
    header('Vary: Origin');
}
if (($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

// ---------- Session (HttpOnly, SameSite=Strict, strict mode) ----------
ini_set('session.use_strict_mode', '1');
ini_set('session.use_only_cookies', '1');
ini_set('session.use_trans_sid', '0');
ini_set('session.gc_maxlifetime', (string) $config['session']['lifetime']);
session_name($config['session']['name']);
$sessionCookie = [
    'path'     => '/',
    'secure'   => (bool) $config['session']['secure'],
    'httponly' => true,
    'samesite' => 'Strict',
];
// Persistent cookie: the login survives closing the browser
session_set_cookie_params(['lifetime' => (int) $config['session']['lifetime']] + $sessionCookie);
session_start();
// Sliding expiry: every request pushes the cookie's end date forward again
setcookie(session_name(), session_id(), ['expires' => time() + (int) $config['session']['lifetime']] + $sessionCookie);

// Idle timeout
$now = time();
if (isset($_SESSION['last_seen']) && $now - $_SESSION['last_seen'] > $config['session']['lifetime']) {
    $_SESSION = [];
    session_regenerate_id(true);
}
$_SESSION['last_seen'] = $now;

// ---------- CSRF: double-submit token bound to the session ----------
if (empty($_SESSION['csrf'])) {
    $_SESSION['csrf'] = bin2hex(random_bytes(32));
}
App\Csrf::sendCookie();

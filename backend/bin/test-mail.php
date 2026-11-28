<?php
declare(strict_types=1);

/**
 * Send a test email using the settings in backend/config/config.php. COMMAND LINE ONLY.
 *
 *   D:\xampp\php\php.exe backend\bin\test-mail.php you@example.com
 */
if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

$config = require __DIR__ . '/../config/config.php';
define('APP_CONFIG', $config);
require __DIR__ . '/../src/Mailer.php';

$to = $argv[1] ?? '';
if (!filter_var($to, FILTER_VALIDATE_EMAIL)) {
    fwrite(STDERR, "Usage: php test-mail.php you@example.com\n");
    exit(1);
}

$driver = $config['mail']['driver'];
echo "Driver: $driver\n";
if ($driver === 'smtp') {
    $s = $config['mail']['smtp'];
    echo "SMTP:   {$s['host']}:{$s['port']} ({$s['encryption']}) as " . ($s['username'] ?: '(no login)') . "\n";
}

// Show mailer errors on screen for this test
ini_set('log_errors', '0');
set_error_handler(fn() => true);
$logFile = __DIR__ . '/../storage/logs/php-error.log';
$before = is_file($logFile) ? filesize($logFile) : 0;

App\Mailer::send($to, 'Test email from Amour',
    "This is a test email.\n\nIf you can read this, email sending works!",
    $config['app_url'], 'Open Amour');

clearstatcache();
$after = is_file($logFile) ? filesize($logFile) : 0;
if ($driver === 'log') {
    echo "[OK] Written to backend/storage/logs/mail.log (driver 'log' does not really send).\n";
} elseif ($after > $before) {
    echo "[X] Failed:\n" . substr((string) file_get_contents($logFile), $before) . "\n";
    exit(1);
} else {
    echo "[OK] Sent to $to - check the inbox (and spam folder).\n";
}

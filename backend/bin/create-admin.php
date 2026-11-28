<?php
declare(strict_types=1);

/**
 * Create (or reset the password of) an admin account. COMMAND LINE ONLY.
 *
 *   D:\xampp\php\php.exe backend\bin\create-admin.php admin@example.com
 *
 * You will be asked for the password. There is intentionally no web page
 * to create admins, so nobody can sign themselves up as an admin.
 */

if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

$config = require __DIR__ . '/../config/config.php';
define('APP_CONFIG', $config);

$email = strtolower(trim($argv[1] ?? ''));
if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
    fwrite(STDERR, "Usage: php create-admin.php admin@example.com\n");
    exit(1);
}

echo "Password for $email (min 12 chars, upper, lower, number, symbol): ";
$pass = rtrim((string) fgets(STDIN), "\r\n");
echo "Repeat password: ";
$again = rtrim((string) fgets(STDIN), "\r\n");

if ($pass !== $again) {
    fwrite(STDERR, "Passwords do not match.\n");
    exit(1);
}
if (strlen($pass) < 12 || strlen($pass) > 72
    || !preg_match('/[A-Z]/', $pass) || !preg_match('/[a-z]/', $pass)
    || !preg_match('/\d/', $pass) || !preg_match('/[^A-Za-z0-9]/', $pass)) {
    fwrite(STDERR, "Password too weak: use 12-72 chars with upper-case, lower-case, a number and a symbol.\n");
    exit(1);
}

$c = $config['db'];
try {
    $pdo = new PDO(
        sprintf('mysql:host=%s;port=%d;dbname=%s;charset=%s', $c['host'], $c['port'], $c['name'], $c['charset']),
        $c['user'], $c['pass'],
        [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_EMULATE_PREPARES => false]
    );
} catch (PDOException $e) {
    fwrite(STDERR, 'Database connection failed: ' . $e->getMessage() . "\n");
    exit(1);
}

$hash = password_hash($pass, PASSWORD_DEFAULT);
$st = $pdo->prepare('SELECT id, role FROM users WHERE email = ?');
$st->execute([$email]);
$existing = $st->fetch(PDO::FETCH_ASSOC);

if ($existing && $existing['role'] !== 'admin') {
    fwrite(STDERR, "That email belongs to a member account. Use a separate email for the admin.\n");
    exit(1);
}

if ($existing) {
    $pdo->prepare('UPDATE users SET password_hash = ?, is_active = 1 WHERE id = ?')->execute([$hash, $existing['id']]);
    echo "Admin password updated for $email\n";
} else {
    $pdo->prepare("INSERT INTO users (email, password_hash, role) VALUES (?, ?, 'admin')")->execute([$email, $hash]);
    echo "Admin account created: $email\n";
}
echo "Log in at http://localhost/Dating/admin/login\n";

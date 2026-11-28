<?php
declare(strict_types=1);

/**
 * Run database migrations by hand. COMMAND LINE ONLY.
 *
 *   D:\xampp\php\php.exe backend\bin\migrate.php            uses db.migrate_user / migrate_pass from config
 *   D:\xampp\php\php.exe backend\bin\migrate.php --ask      asks for the MySQL root password instead
 *   D:\xampp\php\php.exe backend\bin\migrate.php --status   lists applied / pending migrations
 */

if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

$config = require __DIR__ . '/../config/config.php';
define('APP_CONFIG', $config);
define('IS_PROD', $config['env'] === 'production');
require __DIR__ . '/../src/Migrator.php';

use App\Migrator;

$args = array_slice($argv, 1);
$c = $config['db'];

if (in_array('--status', $args, true)) {
    try {
        $pdo = new PDO(
            sprintf('mysql:host=%s;port=%d;dbname=%s;charset=%s', $c['host'], $c['port'], $c['name'], $c['charset']),
            $c['user'], $c['pass'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]
        );
        $done = $pdo->query('SELECT version, applied_at FROM schema_migrations')->fetchAll(PDO::FETCH_KEY_PAIR);
    } catch (PDOException $e) {
        $done = [];
        echo "(cannot read schema_migrations: {$e->getMessage()})\n";
    }
    foreach (array_keys(Migrator::files()) as $v) {
        echo str_pad($v, 40) . (isset($done[$v]) ? "applied  {$done[$v]}" : 'PENDING') . "\n";
    }
    exit(0);
}

$user = $pass = null;
if (in_array('--ask', $args, true)) {
    echo 'MySQL admin username [root]: ';
    $user = trim((string) fgets(STDIN)) ?: 'root';
    echo "MySQL password for '$user': ";
    $pass = rtrim((string) fgets(STDIN), "\r\n");
}

try {
    Migrator::forgetState();
    Migrator::run($user, $pass, fn(string $m) => print("[OK] $m\n"));
} catch (Throwable $e) {
    fwrite(STDERR, "[X] Migration failed: " . $e->getMessage() . "\n");
    if ($e instanceof PDOException && (int) ($e->errorInfo[1] ?? 0) === 1045) {
        fwrite(STDERR, "    Wrong MySQL admin password. Set db.migrate_pass in backend/config/config.php, or run with --ask\n");
    }
    exit(1);
}

// Prove the website's own account works
try {
    $pdo = new PDO(
        sprintf('mysql:host=%s;port=%d;dbname=%s;charset=%s', $c['host'], $c['port'], $c['name'], $c['charset']),
        $c['user'], $c['pass'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]
    );
    echo "[OK] Website login as '{$c['user']}' works. Tables: " .
        implode(', ', $pdo->query('SHOW TABLES')->fetchAll(PDO::FETCH_COLUMN)) . "\n";
} catch (PDOException $e) {
    fwrite(STDERR, "[X] Website cannot connect as '{$c['user']}': " . $e->getMessage() . "\n");
    exit(1);
}

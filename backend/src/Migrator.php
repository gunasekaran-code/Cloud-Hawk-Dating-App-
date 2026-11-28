<?php
declare(strict_types=1);

namespace App;

use PDO;

/**
 * Automatic database migrations.
 *
 * Migration files live in database/migrations and run in name order:
 *   001_something.sql   plain SQL, statements separated by ";" at line end
 *   002_something.php   returns function (PDO $pdo): void
 * Applied versions are stored in the `schema_migrations` table, so each file runs once.
 *
 * What it does (all automatic):
 *   1. connects with the migration account (db.migrate_user, e.g. root)
 *   2. CREATE DATABASE IF NOT EXISTS
 *   3. runs every pending migration
 *   4. creates/updates the low-privilege app user (db.user / db.pass) with only
 *      SELECT/INSERT/UPDATE/DELETE rights, so the website never runs as root
 *
 * It only runs when something changed (new migration file, or the DB is missing);
 * a small marker file in storage/ keeps normal requests fast.
 */
final class Migrator
{
    private const LOCK = 'amour_migrate';

    public static function dir(): string
    {
        return dirname(__DIR__, 2) . '/database/migrations';
    }

    private static function marker(): string
    {
        return dirname(__DIR__) . '/storage/migrations.state';
    }

    /** @return array<string,string> version => absolute path, sorted */
    public static function files(): array
    {
        $out = [];
        foreach (glob(self::dir() . '/*.{sql,php}', GLOB_BRACE) ?: [] as $f) {
            $out[pathinfo($f, PATHINFO_FILENAME)] = $f;
        }
        ksort($out, SORT_STRING);
        return $out;
    }

    /** Fingerprint of the migration set + DB target; changes whenever a file is added/edited. */
    private static function fingerprint(): string
    {
        $c = APP_CONFIG['db'];
        $parts = [$c['host'], $c['port'], $c['name'], $c['user']];
        foreach (self::files() as $v => $f) {
            $parts[] = $v . ':' . filemtime($f) . ':' . filesize($f);
        }
        return hash('sha256', implode('|', $parts));
    }

    /** Cheap check used on every request. */
    public static function isUpToDate(): bool
    {
        $m = self::marker();
        return is_file($m) && trim((string) file_get_contents($m)) === self::fingerprint();
    }

    public static function forgetState(): void
    {
        @unlink(self::marker());
        @unlink(self::marker() . '.failed');
    }

    /** After a failed attempt, wait 5 minutes before trying again (keeps requests fast). */
    public static function recentlyFailed(): bool
    {
        $f = self::marker() . '.failed';
        return is_file($f) && time() - (int) file_get_contents($f) < 300;
    }

    public static function markFailed(): void
    {
        @file_put_contents(self::marker() . '.failed', (string) time());
    }

    /**
     * Run all pending migrations. Returns the list of versions applied.
     * $user/$pass override the configured migration account (used by the CLI).
     */
    public static function run(?string $user = null, ?string $pass = null, ?callable $log = null): array
    {
        $c   = APP_CONFIG['db'];
        $log ??= static fn(string $m) => null;

        // Admin mode (root): can create the database + app user.
        // App mode (no migrate_pass configured): runs as the app user, which needs
        // CREATE/ALTER/INDEX/REFERENCES on its own database only.
        if ($user === null) {
            $hasAdmin = ($c['migrate_user'] ?? '') !== '' && (string) ($c['migrate_pass'] ?? '') !== '';
            $user = $hasAdmin ? $c['migrate_user'] : $c['user'];
            $pass = $hasAdmin ? (string) $c['migrate_pass'] : $c['pass'];
        }

        if (!preg_match('/^[A-Za-z0-9_]{1,64}$/', $c['name'])) {
            throw new \RuntimeException('Invalid database name in config');
        }
        $db = $c['name'];

        $pdo = new PDO(
            sprintf('mysql:host=%s;port=%d;charset=%s', $c['host'], $c['port'], $c['charset']),
            $user, (string) $pass,
            [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]
        );
        $log("Connected to MySQL " . $pdo->query('SELECT VERSION()')->fetchColumn() . " as $user");

        // Only one process migrates at a time
        if ((int) $pdo->query("SELECT GET_LOCK('" . self::LOCK . "', 30)")->fetchColumn() !== 1) {
            throw new \RuntimeException('Another migration is running, try again');
        }

        try {
            $exists = $pdo->prepare('SELECT 1 FROM information_schema.SCHEMATA WHERE SCHEMA_NAME = ?');
            $exists->execute([$db]);
            if (!$exists->fetchColumn()) {
                $pdo->exec("CREATE DATABASE `$db` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci");
                $log("Created database $db");
            }
            $pdo->exec("USE `$db`");
            $pdo->exec(
                'CREATE TABLE IF NOT EXISTS schema_migrations (
                   version    VARCHAR(100) PRIMARY KEY,
                   applied_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
                 ) ENGINE=InnoDB'
            );

            $done = array_flip($pdo->query('SELECT version FROM schema_migrations')->fetchAll(PDO::FETCH_COLUMN));
            $applied = [];

            foreach (self::files() as $version => $file) {
                if (isset($done[$version])) {
                    continue;
                }
                $log("Applying $version ...");
                if (str_ends_with($file, '.php')) {
                    $fn = require $file;
                    $fn($pdo);
                } else {
                    foreach (self::splitSql((string) file_get_contents($file)) as $stmt) {
                        $pdo->exec($stmt);
                    }
                }
                $pdo->prepare('INSERT INTO schema_migrations (version) VALUES (?)')->execute([$version]);
                $applied[] = $version;
            }
            $log($applied ? 'Applied: ' . implode(', ', $applied) : 'Database already up to date');

            if ($user !== $c['user']) {
                self::provisionAppUser($pdo, $db, $log);
            }

            @file_put_contents(self::marker(), self::fingerprint());
            @unlink(self::marker() . '.failed');
            return $applied;
        } finally {
            $pdo->query("SELECT RELEASE_LOCK('" . self::LOCK . "')");
        }
    }

    /** Create/refresh the website's own low-privilege MySQL account from config. */
    private static function provisionAppUser(PDO $pdo, string $db, callable $log): void
    {
        $c = APP_CONFIG['db'];
        if ($c['user'] === 'root') {
            return;
        }
        $u = $pdo->quote($c['user']);
        $p = $pdo->quote($c['pass']);
        foreach (['localhost', '127.0.0.1'] as $host) {
            $h = $pdo->quote($host);
            $pdo->exec("CREATE USER IF NOT EXISTS $u@$h IDENTIFIED BY $p");
            $pdo->exec("ALTER USER $u@$h IDENTIFIED BY $p");
            // Data rights + schema rights on ITS OWN database only (so future migrations
            // run automatically without root). No DROP, no access to other databases.
            $pdo->exec("GRANT SELECT, INSERT, UPDATE, DELETE, CREATE, ALTER, INDEX, REFERENCES ON `$db`.* TO $u@$h");
        }
        $pdo->exec('FLUSH PRIVILEGES');
        $log("App user '{$c['user']}' ready (rights limited to database $db)");
    }

    /** Split a SQL file into statements (strips -- comments; ';' must end a line). */
    private static function splitSql(string $sql): array
    {
        $sql = preg_replace('/^\s*--.*$/m', '', $sql) ?? '';
        $parts = preg_split('/;\s*$/m', $sql) ?: [];
        return array_values(array_filter(array_map('trim', $parts), fn($s) => $s !== ''));
    }
}

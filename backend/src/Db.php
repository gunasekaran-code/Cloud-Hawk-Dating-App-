<?php
declare(strict_types=1);

namespace App;

use PDO;

final class Db
{
    private static ?PDO $pdo = null;

    public static function pdo(): PDO
    {
        if (self::$pdo !== null) {
            return self::$pdo;
        }
        $auto = (bool) (APP_CONFIG['db']['auto_migrate'] ?? false);
        $migrateError = null;

        // 1. New migration files (or first run)? Migrate before connecting.
        if ($auto && !Migrator::isUpToDate() && !Migrator::recentlyFailed()) {
            $migrateError = self::tryMigrate();
        }

        // 2. Connect as the low-privilege app user.
        try {
            self::$pdo = self::connect();
        } catch (\PDOException $e) {
            $code = (int) ($e->errorInfo[1] ?? $e->getCode());
            // Database dropped or app user missing -> one more migration attempt, then retry.
            if ($auto && $migrateError === null && in_array($code, [1045, 1049], true)) {
                Migrator::forgetState();
                $migrateError = self::tryMigrate();
                try {
                    self::$pdo = self::connect();
                } catch (\PDOException $e2) {
                    self::fail($e2, $migrateError);
                }
            } else {
                self::fail($e, $migrateError);
            }
        }
        // Migration failed but the site can still connect: keep serving (warning is in the log).
        return self::$pdo;
    }

    /** Returns null on success, or the error. Never throws. */
    private static function tryMigrate(): ?\Throwable
    {
        try {
            Migrator::run(null, null, static fn(string $m) => error_log('[migrate] ' . $m));
            return null;
        } catch (\Throwable $e) {
            error_log('[migrate] FAILED (will retry in 5 min): ' . $e->getMessage());
            Migrator::markFailed();
            return $e;
        }
    }

    private static function connect(): PDO
    {
        $c = APP_CONFIG['db'];
        $dsn = sprintf('mysql:host=%s;port=%d;dbname=%s;charset=%s', $c['host'], $c['port'], $c['name'], $c['charset']);
        return new PDO($dsn, $c['user'], $c['pass'], [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES   => false,   // real server-side prepared statements
            PDO::ATTR_STRINGIFY_FETCHES  => false,
        ]);
    }

    private static function fail(\PDOException $e, ?\Throwable $migrateError = null): never
    {
        error_log('DB connection failed: ' . $e->getMessage());
        $hint = '';
        if (!IS_PROD) {
            $hint = match ((int) ($e->errorInfo[1] ?? $e->getCode())) {
                1045    => ' (dev hint: MySQL rejected db.user/db.pass. For the first setup put your MySQL root password in backend/config/config.php → db.migrate_pass, or run: php backend/bin/migrate.php --ask)',
                1049    => ' (dev hint: database does not exist yet. Put your MySQL root password in db.migrate_pass, or run: php backend/bin/migrate.php --ask)',
                2002    => ' (dev hint: MySQL server is not running)',
                default => ' (dev hint: see backend/storage/logs/php-error.log)',
            };
            if ($migrateError) {
                $hint .= ' [auto-migration error: ' . $migrateError->getMessage() . ']';
            }
        }
        throw new HttpException(503, 'Database unavailable' . $hint);
    }

    /** Every query goes through a prepared statement. Never concatenate user input into SQL. */
    public static function run(string $sql, array $params = []): \PDOStatement
    {
        $st = self::pdo()->prepare($sql);
        $st->execute($params);
        return $st;
    }

    public static function one(string $sql, array $params = []): ?array
    {
        $row = self::run($sql, $params)->fetch();
        return $row === false ? null : $row;
    }

    public static function all(string $sql, array $params = []): array
    {
        return self::run($sql, $params)->fetchAll();
    }
}

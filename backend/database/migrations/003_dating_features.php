<?php
declare(strict_types=1);

/**
 * 003: richer profiles, super likes, online status, verification,
 *      email verification + password reset tokens, pause profile.
 * Idempotent: every change is skipped if it already exists.
 */
return function (PDO $pdo): void {
    $hasColumn = function (string $table, string $column) use ($pdo): bool {
        $st = $pdo->prepare(
            'SELECT COUNT(*) FROM information_schema.COLUMNS
              WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? AND COLUMN_NAME = ?'
        );
        $st->execute([$table, $column]);
        return (int) $st->fetchColumn() > 0;
    };
    $add = function (string $table, string $column, string $definition) use ($pdo, $hasColumn): void {
        if (!$hasColumn($table, $column)) {
            $pdo->exec("ALTER TABLE `$table` ADD COLUMN `$column` $definition");
        }
    };

    // ---- users ----
    $add('users', 'last_active_at',    'DATETIME NULL AFTER last_login_at');
    $add('users', 'email_verified_at', 'DATETIME NULL AFTER last_active_at');
    $add('users', 'is_verified',       "TINYINT(1) NOT NULL DEFAULT 0 COMMENT 'verified badge, set by admin' AFTER is_active");

    // ---- profiles ----
    $add('profiles', 'relationship_goal', "ENUM('long_term','short_term','marriage','friendship','not_sure') NULL");
    $add('profiles', 'height_cm',         'SMALLINT UNSIGNED NULL');
    $add('profiles', 'education',         'VARCHAR(80) NULL');
    $add('profiles', 'languages',         'VARCHAR(120) NULL');
    $add('profiles', 'drinking',          "ENUM('never','socially','often') NULL");
    $add('profiles', 'smoking',           "ENUM('never','socially','often') NULL");
    $add('profiles', 'is_paused',         "TINYINT(1) NOT NULL DEFAULT 0 COMMENT 'hidden from discover'");

    // ---- super likes ----
    $pdo->exec("ALTER TABLE swipes MODIFY action ENUM('like','pass','superlike') NOT NULL");

    // ---- one-time tokens (email verification, password reset) ----
    $pdo->exec("
        CREATE TABLE IF NOT EXISTS user_tokens (
          id          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
          user_id     INT UNSIGNED NOT NULL,
          type        ENUM('verify_email','reset_password') NOT NULL,
          token_hash  CHAR(64) NOT NULL,             -- sha256 of the token; raw token is only in the email
          expires_at  DATETIME NOT NULL,
          used_at     DATETIME NULL,
          created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
          UNIQUE KEY uq_token_hash (token_hash),
          KEY idx_tokens_user (user_id, type),
          CONSTRAINT fk_tokens_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        ) ENGINE=InnoDB
    ");
};

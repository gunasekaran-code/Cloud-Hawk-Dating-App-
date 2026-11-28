<?php
declare(strict_types=1);

/**
 * 005: distance matching, message safety filter, selfie verification,
 *      typing indicator, email notification preferences.
 * Idempotent.
 */
return function (PDO $pdo): void {
    $hasColumn = function (string $table, string $column) use ($pdo): bool {
        $st = $pdo->prepare('SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? AND COLUMN_NAME = ?');
        $st->execute([$table, $column]);
        return (int) $st->fetchColumn() > 0;
    };
    $add = function (string $table, string $column, string $def) use ($pdo, $hasColumn): void {
        if (!$hasColumn($table, $column)) $pdo->exec("ALTER TABLE `$table` ADD COLUMN `$column` $def");
    };

    // ---- Distance (stored rounded to ~1 km for privacy) ----
    $add('profiles', 'lat',              'DECIMAL(6,2) NULL');
    $add('profiles', 'lng',              'DECIMAL(6,2) NULL');
    $add('profiles', 'max_distance_km',  'SMALLINT UNSIGNED NOT NULL DEFAULT 50');

    // ---- Email notifications ----
    $add('users', 'email_notifications', 'TINYINT(1) NOT NULL DEFAULT 1');

    // ---- Message safety filter ----
    $add('messages', 'flag', "ENUM('contact','money','link') NULL COMMENT 'set by the safety filter'");
    $pdo->exec("
        CREATE TABLE IF NOT EXISTS message_flags (
          id          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
          message_id  BIGINT UNSIGNED NOT NULL,
          sender_id   INT UNSIGNED NOT NULL,
          reason      ENUM('contact','money','link') NOT NULL,
          matched     VARCHAR(100) NOT NULL,
          status      ENUM('open','reviewed') NOT NULL DEFAULT 'open',
          created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
          KEY idx_flags_status (status, id),
          CONSTRAINT fk_flag_msg    FOREIGN KEY (message_id) REFERENCES messages(id) ON DELETE CASCADE,
          CONSTRAINT fk_flag_sender FOREIGN KEY (sender_id)  REFERENCES users(id)    ON DELETE CASCADE
        ) ENGINE=InnoDB
    ");

    // ---- Selfie verification ----
    $pdo->exec("
        CREATE TABLE IF NOT EXISTS verification_requests (
          id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
          user_id        INT UNSIGNED NOT NULL,
          pose           VARCHAR(40)  NOT NULL,
          file_name      CHAR(36)     NOT NULL,
          status         ENUM('pending','approved','rejected') NOT NULL DEFAULT 'pending',
          reject_reason  VARCHAR(200) NULL,
          reviewed_by    INT UNSIGNED NULL,
          reviewed_at    DATETIME NULL,
          created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
          KEY idx_ver_status (status, id),
          KEY idx_ver_user (user_id),
          CONSTRAINT fk_ver_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        ) ENGINE=InnoDB
    ");

    // ---- Typing indicator ----
    $pdo->exec("
        CREATE TABLE IF NOT EXISTS chat_typing (
          match_id   INT UNSIGNED NOT NULL,
          user_id    INT UNSIGNED NOT NULL,
          typed_at   DATETIME(3) NOT NULL,
          PRIMARY KEY (match_id, user_id),
          CONSTRAINT fk_typing_match FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE CASCADE,
          CONSTRAINT fk_typing_user  FOREIGN KEY (user_id)  REFERENCES users(id)   ON DELETE CASCADE
        ) ENGINE=InnoDB
    ");
};

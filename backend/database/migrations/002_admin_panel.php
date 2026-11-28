<?php
declare(strict_types=1);

/**
 * 002: admin panel support.
 *  - users.role column (skipped if the table already has it)
 *  - admin_actions audit log table
 */
return function (PDO $pdo): void {
    $hasRole = (int) $pdo->query(
        "SELECT COUNT(*) FROM information_schema.COLUMNS
          WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'users' AND COLUMN_NAME = 'role'"
    )->fetchColumn();

    if (!$hasRole) {
        $pdo->exec("ALTER TABLE users ADD COLUMN role ENUM('user','admin') NOT NULL DEFAULT 'user' AFTER password_hash");
    }

    $pdo->exec("
        CREATE TABLE IF NOT EXISTS admin_actions (
          id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
          admin_id        INT UNSIGNED NOT NULL,
          action          VARCHAR(40)  NOT NULL,
          target_type     VARCHAR(20)  NOT NULL,
          target_id       INT UNSIGNED NOT NULL,
          details         VARCHAR(255) NULL,
          ip              VARCHAR(45)  NOT NULL,
          created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
          KEY idx_admin_actions_created (created_at)
        ) ENGINE=InnoDB
    ");
};

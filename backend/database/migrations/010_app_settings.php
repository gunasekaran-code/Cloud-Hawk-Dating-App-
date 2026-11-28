<?php
declare(strict_types=1);

/**
 * 010: settings admins can change from the panel (instead of editing config.php).
 * Values are strings; App\Settings casts them. A missing row = use the config default.
 * Idempotent.
 */
return function (PDO $pdo): void {
    $pdo->exec("CREATE TABLE IF NOT EXISTS app_settings (
        name        VARCHAR(64)  NOT NULL PRIMARY KEY,
        value       VARCHAR(255) NOT NULL,
        updated_by  INT UNSIGNED NULL,
        updated_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
};

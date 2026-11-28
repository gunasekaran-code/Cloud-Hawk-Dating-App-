<?php
declare(strict_types=1);

/**
 * 007: member settings page — phone, app language, haptic feedback,
 *      show online status, message email notifications.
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

    $add('users', 'phone',             'VARCHAR(20) NULL AFTER full_name');
    $add('users', 'language',          "VARCHAR(10) NOT NULL DEFAULT 'auto' COMMENT 'auto = phone/browser language'");
    $add('users', 'haptics',           'TINYINT(1) NOT NULL DEFAULT 1');
    $add('users', 'show_online',       'TINYINT(1) NOT NULL DEFAULT 1 COMMENT \'0 = hide "Active now" from others\'');
    $add('users', 'notify_messages',   'TINYINT(1) NOT NULL DEFAULT 1 COMMENT \'email about new messages while offline\'');
    $add('users', 'last_msg_email_at', 'DATETIME NULL');
};

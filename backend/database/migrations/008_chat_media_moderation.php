<?php
declare(strict_types=1);

/**
 * 008: photo/video messages in chat + automatic block for abusive language.
 *  - messages: optional attachment (image / video)
 *  - message_flags: new reason 'abuse'; abusive messages are NOT stored as messages,
 *    so the flag keeps the match id and a short excerpt instead
 *  - users: why/when an account was suspended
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

    // ---- chat attachments ----
    $add('messages', 'attachment_type', "ENUM('image','video') NULL");
    $add('messages', 'attachment_file', 'VARCHAR(48) NULL');
    $add('messages', 'attachment_mime', 'VARCHAR(40) NULL');

    // ---- abuse flags ----
    $pdo->exec("ALTER TABLE message_flags
        MODIFY message_id BIGINT UNSIGNED NULL,
        MODIFY reason ENUM('contact','money','link','abuse') NOT NULL");
    $add('message_flags', 'match_id', 'INT UNSIGNED NULL');
    $add('message_flags', 'excerpt',  'VARCHAR(300) NULL COMMENT \'text of a blocked (not delivered) message\'');

    // ---- suspension details ----
    $add('users', 'suspended_at',     'DATETIME NULL');
    $add('users', 'suspended_reason', 'VARCHAR(200) NULL');
};

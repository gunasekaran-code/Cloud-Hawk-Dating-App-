<?php
declare(strict_types=1);

/**
 * 006: sign-up with email code + 10-step onboarding.
 *  - profile basics become nullable (filled step by step after the account is created)
 *  - onboarding progress, gender identity + "show on my profile", preferred height unit
 *  - photo ordering (2 main + 4 secondary slots)
 *  - 6-digit email verification codes
 * Existing members are marked as already onboarded so nothing changes for them.
 * Idempotent.
 */
return function (PDO $pdo): void {
    $hasColumn = function (string $table, string $column) use ($pdo): bool {
        $st = $pdo->prepare('SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? AND COLUMN_NAME = ?');
        $st->execute([$table, $column]);
        return (int) $st->fetchColumn() > 0;
    };
    $add = function (string $table, string $column, string $def) use ($pdo, $hasColumn): bool {
        if ($hasColumn($table, $column)) return false;
        $pdo->exec("ALTER TABLE `$table` ADD COLUMN `$column` $def");
        return true;
    };

    // ---- users ----
    $add('users', 'full_name', 'VARCHAR(100) NULL AFTER email');

    // ---- profiles: basics are now filled during onboarding ----
    $pdo->exec("ALTER TABLE profiles
        MODIFY birth_date    DATE NULL,
        MODIFY gender        ENUM('male','female','other') NULL,
        MODIFY interested_in ENUM('male','female','everyone') NULL,
        MODIFY interests     VARCHAR(500) NULL");
    $add('profiles', 'gender_identity', "VARCHAR(40) NULL COMMENT 'label the member chose, e.g. Non-binary'");
    $add('profiles', 'show_gender',     'TINYINT(1) NOT NULL DEFAULT 1');
    $add('profiles', 'height_unit',     "ENUM('cm','ft') NOT NULL DEFAULT 'cm'");
    $add('profiles', 'onboarding_step', 'TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT \'last completed step (0-10)\'');
    if ($add('profiles', 'onboarded_at', 'DATETIME NULL')) {
        $pdo->exec('UPDATE profiles SET onboarded_at = NOW(), onboarding_step = 10 WHERE birth_date IS NOT NULL');
    }

    // ---- photo order: position 0-1 = main photos, 2-5 = secondary ----
    if ($add('photos', 'position', 'TINYINT UNSIGNED NOT NULL DEFAULT 0')) {
        $rows = $pdo->query('SELECT id, user_id FROM photos ORDER BY user_id, is_primary DESC, id')->fetchAll(PDO::FETCH_ASSOC);
        $upd = $pdo->prepare('UPDATE photos SET position = ? WHERE id = ?');
        $pos = [];
        foreach ($rows as $r) {
            $n = $pos[$r['user_id']] = ($pos[$r['user_id']] ?? -1) + 1;
            $upd->execute([$n, $r['id']]);
        }
    }

    // ---- 6-digit email verification codes (only a hash is stored) ----
    $pdo->exec("
        CREATE TABLE IF NOT EXISTS email_codes (
          user_id     INT UNSIGNED PRIMARY KEY,
          code_hash   CHAR(64) NOT NULL,
          attempts    TINYINT UNSIGNED NOT NULL DEFAULT 0,
          expires_at  DATETIME NOT NULL,
          created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
          CONSTRAINT fk_email_codes_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        ) ENGINE=InnoDB
    ");
};

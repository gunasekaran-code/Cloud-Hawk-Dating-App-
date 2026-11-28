<?php
declare(strict_types=1);

/**
 * 011: "Save for later" - a private bookmark list of profiles.
 * Saving does not like/pass anyone and the other person is never told. Idempotent.
 */
return function (PDO $pdo): void {
    $pdo->exec("CREATE TABLE IF NOT EXISTS saved_profiles (
        user_id     INT UNSIGNED NOT NULL,
        target_id   INT UNSIGNED NOT NULL,
        created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
        PRIMARY KEY (user_id, target_id),
        KEY idx_saved_target (target_id),
        CONSTRAINT fk_saved_user   FOREIGN KEY (user_id)   REFERENCES users(id) ON DELETE CASCADE,
        CONSTRAINT fk_saved_target FOREIGN KEY (target_id) REFERENCES users(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
};

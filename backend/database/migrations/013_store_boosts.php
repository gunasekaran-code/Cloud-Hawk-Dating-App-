<?php
declare(strict_types=1);

/**
 * 013: Super Like packs and Boosts.
 *  - profiles.superlike_credits: bought Super Likes (used after the free daily ones, never expire)
 *  - profiles.boost_credits / boost_until: a Boost shows you first in Discover for 24 hours
 *  - purchases: every pack bought (status 'demo' while no payment gateway is connected)
 * Idempotent.
 */
return function (PDO $pdo): void {
    $hasColumn = function (string $column) use ($pdo): bool {
        $st = $pdo->prepare("SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'profiles' AND COLUMN_NAME = ?");
        $st->execute([$column]);
        return (int) $st->fetchColumn() > 0;
    };
    foreach ([
        'superlike_credits' => 'INT UNSIGNED NOT NULL DEFAULT 0',
        'boost_credits'     => 'INT UNSIGNED NOT NULL DEFAULT 0',
        'boost_until'       => 'DATETIME NULL',
    ] as $name => $def) {
        if (!$hasColumn($name)) $pdo->exec("ALTER TABLE profiles ADD COLUMN `$name` $def");
    }

    $pdo->exec("CREATE TABLE IF NOT EXISTS purchases (
        id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
        user_id       INT UNSIGNED NOT NULL,
        product       ENUM('superlikes','boosts') NOT NULL,
        quantity      INT UNSIGNED NOT NULL,
        amount_paise  INT UNSIGNED NOT NULL,
        status        ENUM('demo','paid','refunded') NOT NULL,
        created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
        KEY idx_purchases_user (user_id, created_at),
        CONSTRAINT fk_purchase_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
};

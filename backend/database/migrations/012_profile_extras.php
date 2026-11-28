<?php
declare(strict_types=1);

/**
 * 012: the new Edit profile page.
 *  - teasers: up to 3 prompt answers, JSON [{"q": "...", "a": "..."}]
 *  - places:  up to 10 favourite places (comma separated)
 *  - kids / sport / food_habits: more "About" answers
 *  - voice_*: a short voice intro recorded in the app (file lives in storage/uploads/voice)
 * Idempotent.
 */
return function (PDO $pdo): void {
    $hasColumn = function (string $column) use ($pdo): bool {
        $st = $pdo->prepare("SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'profiles' AND COLUMN_NAME = ?");
        $st->execute([$column]);
        return (int) $st->fetchColumn() > 0;
    };
    $cols = [
        'teasers'        => 'TEXT NULL',
        'places'         => 'VARCHAR(600) NULL',
        'kids'           => "ENUM('have','want','dont_want','not_sure') NULL",
        'sport'          => "ENUM('never','sometimes','regularly') NULL",
        'food_habits'    => "ENUM('veg','non_veg','eggetarian','vegan','jain') NULL",
        'voice_file'     => 'VARCHAR(64) NULL',
        'voice_mime'     => 'VARCHAR(40) NULL',
        'voice_seconds'  => 'TINYINT UNSIGNED NULL',
        'voice_at'       => 'DATETIME NULL',
    ];
    foreach ($cols as $name => $def) {
        if (!$hasColumn($name)) $pdo->exec("ALTER TABLE profiles ADD COLUMN `$name` $def");
    }
};

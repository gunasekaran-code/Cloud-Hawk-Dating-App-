<?php
declare(strict_types=1);

/**
 * 009: "Pass" on the Likes page = 'skip'.
 * A skip only removes the person from "Likes you"; unlike a real pass it does NOT hide
 * them from Discover. Idempotent.
 */
return function (PDO $pdo): void {
    $pdo->exec("ALTER TABLE swipes MODIFY action ENUM('like','pass','superlike','skip') NOT NULL");
};

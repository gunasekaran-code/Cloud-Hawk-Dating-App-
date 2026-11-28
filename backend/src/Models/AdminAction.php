<?php
declare(strict_types=1);

namespace App\Models;

use App\Db;

/** Table `admin_actions`: audit log of everything an admin does. */
final class AdminAction
{
    public static function log(int $adminId, string $action, string $type, int $targetId, ?string $details, string $ip): void
    {
        Db::run(
            'INSERT INTO admin_actions (admin_id, action, target_type, target_id, details, ip) VALUES (?, ?, ?, ?, ?, ?)',
            [$adminId, $action, $type, $targetId, $details !== null ? mb_substr($details, 0, 255) : null, $ip]
        );
    }

    /** Newest actions with the admin's email and (for members) the target's name. */
    public static function recent(int $limit = 5): array
    {
        $limit = max(1, min(100, $limit));
        return Db::all(
            "SELECT a.action, a.target_type, a.target_id, a.details, a.created_at, u.email AS admin_email,
                    tp.display_name AS target_name
               FROM admin_actions a
               LEFT JOIN users u ON u.id = a.admin_id
               LEFT JOIN profiles tp ON a.target_type = 'user' AND tp.user_id = a.target_id
              ORDER BY a.id DESC LIMIT $limit"
        );
    }
}

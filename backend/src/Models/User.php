<?php
declare(strict_types=1);

namespace App\Models;

use App\Db;

/** Table `users`: accounts (members and admins). */
final class User
{
    public static function exists(int $id): bool
    {
        return (bool) Db::one('SELECT 1 FROM users WHERE id = ?', [$id]);
    }

    /** A member account (role = user), active or not. */
    public static function memberExists(int $id): bool
    {
        return (bool) Db::one("SELECT 1 FROM users WHERE id = ? AND role = 'user'", [$id]);
    }

    public static function isActiveMember(int $id): bool
    {
        return (bool) Db::one("SELECT 1 FROM users WHERE id = ? AND is_active = 1 AND role = 'user'", [$id]);
    }

    public static function emailTaken(string $email): bool
    {
        return (bool) Db::one('SELECT id FROM users WHERE email = ?', [$email]);
    }

    /** New member account; returns its id. */
    public static function create(string $email, string $fullName, string $password): int
    {
        Db::run('INSERT INTO users (email, full_name, password_hash) VALUES (?, ?, ?)', [
            $email, $fullName, password_hash($password, PASSWORD_DEFAULT),   // bcrypt, salted
        ]);
        return (int) Db::pdo()->lastInsertId();
    }

    public static function findMemberForLogin(string $email): ?array
    {
        return Db::one("SELECT id, password_hash, is_active, suspended_reason FROM users WHERE email = ? AND role = 'user'", [$email]);
    }

    public static function findAdminForLogin(string $email): ?array
    {
        return Db::one("SELECT id, email, password_hash FROM users WHERE email = ? AND role = 'admin' AND is_active = 1", [$email]);
    }

    public static function findActiveAdmin(int $id): ?array
    {
        return Db::one("SELECT id, email FROM users WHERE id = ? AND role = 'admin' AND is_active = 1", [$id]);
    }

    public static function findActiveMemberIdByEmail(string $email): ?int
    {
        $u = Db::one("SELECT id FROM users WHERE email = ? AND role = 'user' AND is_active = 1", [$email]);
        return $u ? (int) $u['id'] : null;
    }

    public static function passwordHash(int $id): ?string
    {
        return Db::one('SELECT password_hash FROM users WHERE id = ?', [$id])['password_hash'] ?? null;
    }

    /** Re-hash after login when the algorithm/cost changed (does not count as a password change). */
    public static function rehash(int $id, string $password): void
    {
        Db::run('UPDATE users SET password_hash = ? WHERE id = ?', [password_hash($password, PASSWORD_DEFAULT), $id]);
    }

    /** A real password change: other sessions become invalid. */
    public static function changePassword(int $id, string $password, bool $alsoVerifyEmail = false): void
    {
        Db::run(
            'UPDATE users SET password_hash = ?, password_changed_at = NOW()'
            . ($alsoVerifyEmail ? ', email_verified_at = COALESCE(email_verified_at, NOW())' : '')
            . ' WHERE id = ?',
            [password_hash($password, PASSWORD_DEFAULT), $id]
        );
    }

    public static function touchLogin(int $id): void
    {
        Db::run('UPDATE users SET last_login_at = NOW() WHERE id = ?', [$id]);
    }

    /** ['email' => ..., 'email_verified_at' => ...] */
    public static function emailInfo(int $id): ?array
    {
        return Db::one('SELECT email, email_verified_at FROM users WHERE id = ?', [$id]);
    }

    public static function isEmailVerified(int $id): bool
    {
        return (Db::one('SELECT email_verified_at FROM users WHERE id = ?', [$id])['email_verified_at'] ?? null) !== null;
    }

    public static function markEmailVerified(int $id): void
    {
        Db::run('UPDATE users SET email_verified_at = COALESCE(email_verified_at, NOW()) WHERE id = ?', [$id]);
    }

    public static function isVerified(int $id): bool
    {
        return (bool) (Db::one('SELECT is_verified FROM users WHERE id = ?', [$id])['is_verified'] ?? false);
    }

    public static function setVerified(int $id, bool $verified): void
    {
        Db::run('UPDATE users SET is_verified = ? WHERE id = ?', [$verified ? 1 : 0, $id]);
    }

    public static function activate(int $id): void
    {
        Db::run('UPDATE users SET is_active = 1, suspended_at = NULL, suspended_reason = NULL WHERE id = ?', [$id]);
    }

    public static function suspend(int $id, string $reason): void
    {
        Db::run('UPDATE users SET is_active = 0, suspended_at = NOW(), suspended_reason = ? WHERE id = ?', [$reason, $id]);
    }

    public static function setEmailNotifications(int $id, bool $on): void
    {
        Db::run('UPDATE users SET email_notifications = ? WHERE id = ?', [$on ? 1 : 0, $id]);
    }

    /** $cols: column => value, column names must be whitelisted by the caller. */
    public static function updateColumns(int $id, array $cols): void
    {
        $sets = [];
        $vals = [];
        foreach ($cols as $c => $v) {
            if (!preg_match('/^[a-z_]+$/', $c)) throw new \LogicException('bad column');
            $sets[] = "`$c` = ?";
            $vals[] = $v;
        }
        $vals[] = $id;
        Db::run('UPDATE users SET ' . implode(', ', $sets) . ' WHERE id = ?', $vals);
    }

    public static function setPersonal(int $id, string $fullName, ?string $phone): void
    {
        Db::run('UPDATE users SET full_name = ?, phone = ? WHERE id = ?', [$fullName, $phone, $id]);
    }

    /** Email address of a member (only role = user). */
    public static function memberEmail(int $id): ?string
    {
        return Db::one("SELECT email FROM users WHERE id = ? AND role = 'user'", [$id])['email'] ?? null;
    }

    /** Deletes the account; everything else cascades. Files must be removed first. */
    public static function delete(int $id): void
    {
        Db::run('DELETE FROM users WHERE id = ?', [$id]);
    }

    // ---- e-mail notifications ----

    /** Who to email about a new match. */
    public static function matchMailInfo(int $id): ?array
    {
        return Db::one(
            'SELECT u.email, u.email_notifications, u.email_verified_at, p.display_name,
                    (u.last_active_at > NOW() - INTERVAL 5 MINUTE) AS online
               FROM users u JOIN profiles p ON p.user_id = u.id WHERE u.id = ?',
            [$id]
        );
    }

    /** Who to email about a new message (active accounts only). */
    public static function messageMailInfo(int $id): ?array
    {
        return Db::one(
            'SELECT email, notify_messages, email_verified_at,
                    (last_active_at > NOW() - INTERVAL 5 MINUTE) AS online,
                    (last_msg_email_at > NOW() - INTERVAL 30 MINUTE) AS recently_emailed
               FROM users WHERE id = ? AND is_active = 1', [$id]);
    }

    public static function markMessageEmailed(int $id): void
    {
        Db::run('UPDATE users SET last_msg_email_at = NOW() WHERE id = ?', [$id]);
    }

    // ---- data export ----

    public static function exportAccount(int $id): ?array
    {
        return Db::one('SELECT id, email, full_name, phone, language, haptics, show_online, notify_messages, email_notifications, created_at, last_login_at, email_verified_at FROM users WHERE id = ?', [$id]);
    }

    // ---- admin ----

    /** Paged member list for the admin panel. */
    public static function adminSearch(string $q, string $status, int $page, int $per): array
    {
        $where  = ["u.role = 'user'"];
        $params = [];
        if ($q !== '') {
            // Escape LIKE wildcards so user input is matched literally
            $like = '%' . addcslashes($q, '%_\\') . '%';
            $where[] = '(u.email LIKE ? OR p.display_name LIKE ? OR p.city LIKE ? OR u.id = ?)';
            array_push($params, $like, $like, $like, ctype_digit($q) ? (int) $q : 0);
        }
        if ($status !== '') {
            $where[] = 'u.is_active = ?';
            $params[] = $status === 'active' ? 1 : 0;
        }
        $whereSql = implode(' AND ', $where);

        $total = (int) Db::one("SELECT COUNT(*) c FROM users u LEFT JOIN profiles p ON p.user_id = u.id WHERE $whereSql", $params)['c'];
        $rows = Db::all(
            "SELECT u.id, u.email, u.is_active, u.is_verified, u.created_at, u.last_login_at,
                    p.display_name, p.gender, p.city, p.birth_date,
                    (SELECT COUNT(*) FROM reports r WHERE r.reported_id = u.id) AS report_count
               FROM users u LEFT JOIN profiles p ON p.user_id = u.id
              WHERE $whereSql
              ORDER BY u.id DESC
              LIMIT $per OFFSET " . (($page - 1) * $per),
            $params
        );
        return ['total' => $total, 'rows' => $rows];
    }

    public static function adminFind(int $id): ?array
    {
        return Db::one("SELECT id, email, is_active, is_verified, email_verified_at, created_at, last_login_at, last_active_at FROM users WHERE id = ? AND role = 'user'", [$id]);
    }
}

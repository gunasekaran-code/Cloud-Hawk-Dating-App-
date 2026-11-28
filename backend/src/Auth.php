<?php
declare(strict_types=1);

namespace App;

/**
 * Two independent session identities in the same session:
 *   - member  ($_SESSION['uid'])       normal dating users — stays logged in (see config session.lifetime)
 *   - admin   ($_SESSION['admin_uid']) site administrators — logged out after 30 min idle
 * Both can be logged in at once in one browser; logging out of one keeps the other.
 */
final class Auth
{
    private const ADMIN_IDLE_SECONDS = 30 * 60;
    private const MEMBER_KEYS = ['uid', 'ua', 'login_at'];
    private const ADMIN_KEYS  = ['admin_uid', 'admin_ua', 'admin_seen'];

    // ---------------- Members ----------------

    public static function login(int $userId): void
    {
        session_regenerate_id(true);           // prevents session fixation
        $_SESSION['uid'] = $userId;
        $_SESSION['login_at'] = time();
        $_SESSION['ua']  = self::uaHash();
        Csrf::rotate();
    }

    /** Log the member out (an admin login in the same browser stays). */
    public static function logout(): void
    {
        self::forget(self::MEMBER_KEYS);
    }

    public static function id(): ?int
    {
        if (!isset($_SESSION['uid'])) {
            return null;
        }
        // Bind the session to the browser user-agent (basic hijack mitigation)
        if (($_SESSION['ua'] ?? '') !== self::uaHash()) {
            self::logout();
            return null;
        }
        return (int) $_SESSION['uid'];
    }

    /** Require a logged-in, active member. Returns the user id. */
    public static function require(): int
    {
        $id = self::id();
        if ($id === null) {
            throw new HttpException(401, 'Please log in');
        }
        $u = Db::one(
            "SELECT is_active, UNIX_TIMESTAMP(password_changed_at) AS pw_changed FROM users WHERE id = ? AND role = 'user'",
            [$id]
        );
        if (!$u || !(int) $u['is_active']) {
            self::logout();
            throw new HttpException(401, 'Account not available');
        }
        // Password changed/reset after this session started -> force re-login everywhere else
        if ($u['pw_changed'] !== null && (int) $u['pw_changed'] > (int) ($_SESSION['login_at'] ?? 0)) {
            self::logout();
            throw new HttpException(401, 'Your password was changed. Please log in again.');
        }
        // Online status (written at most once a minute)
        Db::run(
            'UPDATE users SET last_active_at = NOW()
              WHERE id = ? AND (last_active_at IS NULL OR last_active_at < NOW() - INTERVAL 1 MINUTE)',
            [$id]
        );
        return $id;
    }

    // ---------------- Admins ----------------

    public static function loginAdmin(int $adminId): void
    {
        session_regenerate_id(true);
        $_SESSION['admin_uid']  = $adminId;
        $_SESSION['admin_ua']   = self::uaHash();
        $_SESSION['admin_seen'] = time();
        Csrf::rotate();
    }

    /** Log the admin out (a member login in the same browser stays). */
    public static function logoutAdmin(): void
    {
        self::forget(self::ADMIN_KEYS);
    }

    public static function adminId(): ?int
    {
        if (!isset($_SESSION['admin_uid'])) {
            return null;
        }
        $expired = time() - (int) ($_SESSION['admin_seen'] ?? 0) > self::ADMIN_IDLE_SECONDS;
        if ($expired || ($_SESSION['admin_ua'] ?? '') !== self::uaHash()) {
            self::logoutAdmin();
            return null;
        }
        $_SESSION['admin_seen'] = time();
        return (int) $_SESSION['admin_uid'];
    }

    /** Require a logged-in, active admin (role re-checked in the DB on every request). */
    public static function requireAdmin(): int
    {
        $id = self::adminId();
        if ($id === null) {
            throw new HttpException(401, 'Admin login required');
        }
        $u = Db::one("SELECT 1 FROM users WHERE id = ? AND role = 'admin' AND is_active = 1", [$id]);
        if (!$u) {
            self::logoutAdmin();
            throw new HttpException(401, 'Admin login required');
        }
        return $id;
    }

    // ---------------- helpers ----------------

    /** Remove one identity; new session id + CSRF token so the old ones can't be reused. */
    private static function forget(array $keys): void
    {
        foreach ($keys as $k) unset($_SESSION[$k]);
        session_regenerate_id(true);           // old session id is destroyed
        if (!isset($_SESSION['uid']) && !isset($_SESSION['admin_uid'])) {
            $_SESSION = ['last_seen' => time()];
        }
        $_SESSION['csrf'] = bin2hex(random_bytes(32));
        Csrf::sendCookie();
    }

    private static function uaHash(): string
    {
        return hash('sha256', $_SERVER['HTTP_USER_AGENT'] ?? '');
    }
}

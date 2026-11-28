<?php
declare(strict_types=1);

namespace App\Models;

use App\Db;

/** Numbers for the admin dashboard (read-only, across all tables). */
final class Stats
{
    private static function n(string $sql): int
    {
        return (int) Db::one($sql)['c'];
    }

    /** Headline counts (members, matches, messages, queues waiting for review). */
    public static function overview(): array
    {
        return [
            'users'          => self::n("SELECT COUNT(*) c FROM users WHERE role = 'user'"),
            'active_users'   => self::n("SELECT COUNT(*) c FROM users WHERE role = 'user' AND is_active = 1"),
            'suspended'      => self::n("SELECT COUNT(*) c FROM users WHERE role = 'user' AND is_active = 0"),
            'new_7d'         => self::n("SELECT COUNT(*) c FROM users WHERE role = 'user' AND created_at > NOW() - INTERVAL 7 DAY"),
            'active_24h'     => self::n("SELECT COUNT(*) c FROM users WHERE role = 'user' AND last_login_at > NOW() - INTERVAL 1 DAY"),
            'matches'        => self::n('SELECT COUNT(*) c FROM matches WHERE is_active = 1'),
            'messages'       => self::n('SELECT COUNT(*) c FROM messages'),
            'open_reports'   => self::n("SELECT COUNT(*) c FROM reports WHERE status = 'open'"),
            'pending_verifications' => self::n("SELECT COUNT(*) c FROM verification_requests WHERE status = 'pending'"),
            'open_flags'     => self::n("SELECT COUNT(*) c FROM message_flags WHERE status = 'open'"),
            'verified_users' => self::n("SELECT COUNT(*) c FROM users WHERE role = 'user' AND is_verified = 1"),
        ];
    }

    /**
     * Likes / super likes / passes / skips and new matches, for today and the last 7 days.
     * (A changed swipe keeps only its latest action and time, so these count current decisions.)
     */
    public static function swipes(): array
    {
        $out = [];
        foreach (['today' => 'CURDATE()', 'week' => 'NOW() - INTERVAL 7 DAY'] as $key => $since) {
            $c = Swipe::countsSince($since);
            $matches = self::n("SELECT COUNT(*) c FROM matches WHERE created_at >= $since");
            $liked = $c['likes'] + $c['superlikes'];
            $out[$key] = $c + [
                'matches'    => $matches,
                // share of (super) likes that turned into a match
                'match_rate' => $liked > 0 ? round($matches * 100 / $liked, 1) : 0,
            ];
        }
        return $out;
    }

    /** New members and new matches per day for the last $days days (oldest first, zero-filled). */
    public static function daily(int $days = 14): array
    {
        $days = max(7, min(90, $days));
        $since = "CURDATE() - INTERVAL " . ($days - 1) . " DAY";
        $signups = array_column(Db::all(
            "SELECT DATE(created_at) d, COUNT(*) c FROM users WHERE role = 'user' AND created_at >= $since GROUP BY DATE(created_at)"
        ), 'c', 'd');
        $matches = array_column(Db::all(
            "SELECT DATE(created_at) d, COUNT(*) c FROM matches WHERE created_at >= $since GROUP BY DATE(created_at)"
        ), 'c', 'd');

        $out = [];
        $today = new \DateTimeImmutable(Db::one('SELECT CURDATE() AS d')['d']);   // database clock, same as the queries
        for ($i = $days - 1; $i >= 0; $i--) {
            $d = $today->modify("-$i day")->format('Y-m-d');
            $out[] = ['date' => $d, 'signups' => (int) ($signups[$d] ?? 0), 'matches' => (int) ($matches[$d] ?? 0)];
        }
        return $out;
    }

    /** How far members get: registered → email confirmed → profile finished → first match → verified. */
    public static function funnel(): array
    {
        return [
            ['key' => 'registered',      'label' => 'Registered',       'count' => self::n("SELECT COUNT(*) c FROM users WHERE role = 'user'")],
            ['key' => 'email_confirmed', 'label' => 'Email confirmed',  'count' => self::n("SELECT COUNT(*) c FROM users WHERE role = 'user' AND email_verified_at IS NOT NULL")],
            ['key' => 'onboarded',       'label' => 'Profile finished', 'count' => self::n("SELECT COUNT(*) c FROM users u JOIN profiles p ON p.user_id = u.id WHERE u.role = 'user' AND p.onboarded_at IS NOT NULL")],
            ['key' => 'matched',         'label' => 'Got a match',      'count' => self::n(
                "SELECT COUNT(*) c FROM users u WHERE u.role = 'user'
                    AND EXISTS (SELECT 1 FROM matches m WHERE m.user_a_id = u.id OR m.user_b_id = u.id)")],
            ['key' => 'verified',        'label' => 'Verified',         'count' => self::n("SELECT COUNT(*) c FROM users WHERE role = 'user' AND is_verified = 1")],
        ];
    }

    /** Safety events in the last 7 days. */
    public static function safety(): array
    {
        $week = 'NOW() - INTERVAL 7 DAY';
        return [
            'reports'        => self::n("SELECT COUNT(*) c FROM reports WHERE created_at >= $week"),
            'abuse_blocks'   => self::n("SELECT COUNT(*) c FROM users WHERE role = 'user' AND suspended_reason = 'Abusive language in chat' AND suspended_at >= $week"),
            'admin_suspends' => self::n("SELECT COUNT(*) c FROM users WHERE role = 'user' AND suspended_reason = 'Suspended by admin' AND suspended_at >= $week"),
            'money_warnings' => self::n("SELECT COUNT(*) c FROM message_flags WHERE reason = 'money' AND created_at >= $week"),
            'link_warnings'  => self::n("SELECT COUNT(*) c FROM message_flags WHERE reason = 'link' AND created_at >= $week"),
            'member_blocks'  => self::n("SELECT COUNT(*) c FROM blocks WHERE created_at >= $week"),
        ];
    }
}

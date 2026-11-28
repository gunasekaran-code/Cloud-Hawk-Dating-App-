<?php
declare(strict_types=1);

namespace App\Models;

use App\Db;

/** Table `profiles`: everything shown on a member's profile, plus matching preferences and location. */
final class Profile
{
    /** Columns that are safe to show to other members. */
    private const PUBLIC_COLS = 'u.id, u.is_verified, u.last_active_at, p.display_name, p.birth_date, p.gender, p.city,
        p.bio, p.interests, p.occupation, p.relationship_goal, p.height_cm, p.education, p.languages, p.drinking, p.smoking,
        p.gender_identity, p.show_gender, p.height_unit, u.show_online,
        p.teasers, p.places, p.kids, p.sport, p.food_habits, p.voice_seconds, p.voice_at, (p.voice_file IS NOT NULL) AS has_voice';

    public static function create(int $uid, string $displayName): void
    {
        Db::run('INSERT INTO profiles (user_id, display_name) VALUES (?, ?)', [$uid, $displayName]);
    }

    /** Own profile row: public columns + private account fields and preferences. */
    public static function ownRow(int $uid): ?array
    {
        return Db::one(
            'SELECT ' . self::PUBLIC_COLS . ', u.email, u.email_verified_at, u.email_notifications,
                    u.full_name, u.phone, u.language, u.haptics, u.notify_messages,
                    p.interested_in, p.min_age, p.max_age, p.is_paused, p.max_distance_km,
                    p.onboarding_step, p.onboarded_at,
                    (p.lat IS NOT NULL) AS has_location,
                    (SELECT status FROM verification_requests v WHERE v.user_id = u.id ORDER BY v.id DESC LIMIT 1) AS verification_status
               FROM users u JOIN profiles p ON p.user_id = u.id WHERE u.id = ?',
            [$uid]
        );
    }

    /** Public row of an active, onboarded member (null otherwise). */
    public static function publicRow(int $uid): ?array
    {
        return Db::one(
            'SELECT ' . self::PUBLIC_COLS . ' FROM users u JOIN profiles p ON p.user_id = u.id
              WHERE u.id = ? AND u.is_active = 1 AND p.onboarded_at IS NOT NULL',
            [$uid]
        );
    }

    public static function displayName(int $uid): ?string
    {
        return Db::one('SELECT display_name FROM profiles WHERE user_id = ?', [$uid])['display_name'] ?? null;
    }

    public static function maxDistance(int $uid): int
    {
        return (int) Db::one('SELECT max_distance_km FROM profiles WHERE user_id = ?', [$uid])['max_distance_km'];
    }

    /** Full profile edit (all editable columns at once). */
    public static function update(int $uid, array $f): void
    {
        Db::run(
            'UPDATE profiles SET display_name = ?, gender = ?, interested_in = ?, min_age = ?, max_age = ?,
                    city = ?, bio = ?, interests = ?, occupation = ?, education = ?, languages = ?,
                    relationship_goal = ?, height_cm = ?, drinking = ?, smoking = ?, max_distance_km = ?,
                    gender_identity = ?, show_gender = ?, height_unit = ?,
                    teasers = ?, places = ?, kids = ?, sport = ?, food_habits = ?
              WHERE user_id = ?',
            [$f['display_name'], $f['gender'], $f['interested_in'], $f['min_age'], $f['max_age'],
             $f['city'], $f['bio'], $f['interests'], $f['occupation'], $f['education'], $f['languages'],
             $f['relationship_goal'], $f['height_cm'], $f['drinking'], $f['smoking'], $f['max_distance_km'],
             $f['gender_identity'], $f['show_gender'], $f['height_unit'],
             $f['teasers'], $f['places'], $f['kids'], $f['sport'], $f['food_habits'],
             $uid]
        );
    }

    // ---- voice intro ----

    /** [file, mime] of a member's voice intro, or null. */
    public static function voice(int $uid): ?array
    {
        $r = Db::one('SELECT voice_file, voice_mime FROM profiles WHERE user_id = ? AND voice_file IS NOT NULL', [$uid]);
        return $r ? ['file' => $r['voice_file'], 'mime' => $r['voice_mime']] : null;
    }

    public static function setVoice(int $uid, ?string $file, ?string $mime, ?int $seconds): void
    {
        Db::run('UPDATE profiles SET voice_file = ?, voice_mime = ?, voice_seconds = ?, voice_at = IF(? IS NULL, NULL, NOW()) WHERE user_id = ?',
            [$file, $mime, $seconds, $file, $uid]);
    }

    public static function setPaused(int $uid, bool $paused): void
    {
        Db::run('UPDATE profiles SET is_paused = ? WHERE user_id = ?', [$paused ? 1 : 0, $uid]);
    }

    public static function setPreferences(int $uid, string $interestedIn, int $minAge, int $maxAge, int $maxDistance): void
    {
        Db::run('UPDATE profiles SET interested_in = ?, min_age = ?, max_age = ?, max_distance_km = ? WHERE user_id = ?',
            [$interestedIn, $minAge, $maxAge, $maxDistance, $uid]);
    }

    // ---- onboarding ----

    /** Saves a step's columns (whitelisted names only) and remembers the furthest step. */
    public static function saveOnboardingStep(int $uid, int $step, array $cols): void
    {
        $sets = [];
        $vals = [];
        foreach ($cols as $c => $v) {
            if (!preg_match('/^[a-z_]+$/', $c)) throw new \LogicException('bad column');
            $sets[] = "`$c` = ?";
            $vals[] = $v;
        }
        $sets[] = 'onboarding_step = GREATEST(onboarding_step, ?)';
        $vals[] = $step;
        $vals[] = $uid;
        Db::run('UPDATE profiles SET ' . implode(', ', $sets) . ' WHERE user_id = ?', $vals);
    }

    /** The fields the onboarding checks before the profile goes live. */
    public static function onboardingFields(int $uid): ?array
    {
        return Db::one('SELECT display_name, birth_date, gender_identity, interested_in, height_cm, education,
                               relationship_goal, interests FROM profiles WHERE user_id = ?', [$uid]);
    }

    public static function completeOnboarding(int $uid, int $steps): void
    {
        Db::run('UPDATE profiles SET onboarding_step = ?, onboarded_at = COALESCE(onboarded_at, NOW()) WHERE user_id = ?', [$steps, $uid]);
    }

    // ---- location ----

    public static function locationInfo(int $uid): ?array
    {
        return Db::one('SELECT lat IS NOT NULL AS has_location, max_distance_km FROM profiles WHERE user_id = ?', [$uid]);
    }

    /** Coordinates are rounded to 2 decimals (~1 km) before they are stored. */
    public static function setLocation(int $uid, float $lat, float $lng): void
    {
        Db::run('UPDATE profiles SET lat = ?, lng = ? WHERE user_id = ?', [round($lat, 2), round($lng, 2), $uid]);
    }

    public static function setCity(int $uid, string $city): void
    {
        Db::run('UPDATE profiles SET city = ? WHERE user_id = ?', [$city, $uid]);
    }

    public static function clearLocation(int $uid): void
    {
        Db::run('UPDATE profiles SET lat = NULL, lng = NULL WHERE user_id = ?', [$uid]);
    }

    /** SQL expression: great-circle distance in km between (alias.lat, alias.lng) and (:mylat, :mylng). */
    public static function distanceSql(string $alias = 'p'): string
    {
        return "(6371 * 2 * ASIN(SQRT(
                    POWER(SIN(RADIANS($alias.lat - :mylat) / 2), 2) +
                    COS(RADIANS(:mylat2)) * COS(RADIANS($alias.lat)) *
                    POWER(SIN(RADIANS($alias.lng - :mylng) / 2), 2))))";
    }

    /** Distance in km between two members, or null if either has no location. */
    public static function distanceBetween(int $a, int $b): ?float
    {
        $row = Db::one(
            'SELECT 6371 * 2 * ASIN(SQRT(
                    POWER(SIN(RADIANS(t.lat - me.lat) / 2), 2) +
                    COS(RADIANS(me.lat)) * COS(RADIANS(t.lat)) *
                    POWER(SIN(RADIANS(t.lng - me.lng) / 2), 2))) AS d
               FROM profiles me, profiles t
              WHERE me.user_id = ? AND t.user_id = ? AND me.lat IS NOT NULL AND t.lat IS NOT NULL',
            [$a, $b]
        );
        return $row && $row['d'] !== null ? (float) $row['d'] : null;
    }

    /** Visible members who shared a location, within $km of me, closest first. */
    public static function nearby(int $uid, array $me, int $km): array
    {
        return Db::all(
            'SELECT p.user_id, ' . self::distanceSql('p') . " AS dist
               FROM profiles p
               JOIN users u ON u.id = p.user_id AND u.is_active = 1 AND u.role = 'user'
              WHERE p.user_id <> :me
                AND p.onboarded_at IS NOT NULL AND p.is_paused = 0 AND p.lat IS NOT NULL
                AND (:want = 'everyone' OR p.gender = :want2)
                AND NOT EXISTS (SELECT 1 FROM blocks b
                                 WHERE (b.blocker_id = :me2 AND b.blocked_id = p.user_id)
                                    OR (b.blocker_id = p.user_id AND b.blocked_id = :me3))
             HAVING dist <= :km
              ORDER BY dist ASC, u.last_active_at DESC
              LIMIT 60",
            ['me' => $uid, 'me2' => $uid, 'me3' => $uid, 'want' => $me['interested_in'] ?? 'everyone', 'want2' => $me['interested_in'] ?? 'everyone',
             'mylat' => (float) $me['lat'], 'mylat2' => (float) $me['lat'], 'mylng' => (float) $me['lng'], 'km' => $km]
        );
    }

    public static function nearbyMe(int $uid): ?array
    {
        return Db::one('SELECT lat, lng, interested_in, max_distance_km FROM profiles WHERE user_id = ?', [$uid]);
    }

    // ---- discover ----

    /** What Discover needs to know about me. */
    public static function discoverMe(int $uid): ?array
    {
        return Db::one('SELECT gender, interested_in, min_age, max_age, birth_date, lat, lng, max_distance_km, onboarded_at FROM profiles WHERE user_id = ?', [$uid]);
    }

    /**
     * Candidates that match BOTH members' gender and age preferences, not swiped yet
     * (a Likes-page "skip" does not count), not blocked either way.
     * $filters: goal, city, photos, verified, distance (km or null). $me from discoverMe().
     */
    public static function discoverCandidates(int $uid, array $me, int $myAge, array $filters): array
    {
        $where = [];
        $params = [
            'me' => $uid, 'me2' => $uid, 'me3' => $uid, 'me4' => $uid, 'me5' => $uid,
            'want' => $me['interested_in'], 'want2' => $me['interested_in'],
            'mygender' => $me['gender'],
            'minage' => (int) $me['min_age'], 'maxage' => (int) $me['max_age'],
            'myage' => $myAge,
        ];
        if ($filters['goal'] !== null) {
            $where[] = 'p.relationship_goal = :goal';
            $params['goal'] = $filters['goal'];
        }
        if ($filters['city'] !== '') {
            $where[] = 'p.city LIKE :city';
            $params['city'] = '%' . addcslashes($filters['city'], '%_\\') . '%';
        }
        if ($filters['photos']) {
            $where[] = 'EXISTS (SELECT 1 FROM photos ph2 WHERE ph2.user_id = p.user_id)';
        }
        if ($filters['verified']) {
            $where[] = 'u.is_verified = 1';
        }
        $extra = $where ? ' AND ' . implode(' AND ', $where) : '';

        // Distance (only when I have shared my approximate location)
        $distSql = 'NULL';
        $having = '';
        if ($me['lat'] !== null) {
            $distSql = self::distanceSql('p');
            $params += ['mylat' => (float) $me['lat'], 'mylat2' => (float) $me['lat'], 'mylng' => (float) $me['lng']];
            if ($filters['distance'] !== null) {
                // Explicit "within X km" filter: only people with a known location
                $having = 'HAVING dist IS NOT NULL AND dist <= :dmax';
                $params['dmax'] = $filters['distance'];
            } else {
                // Both people's max-distance settings must allow it; unknown locations still shown (after nearby)
                $having = 'HAVING dist IS NULL OR dist <= LEAST(:mymax, their_max)';
                $params['mymax'] = (int) $me['max_distance_km'];
            }
        }

        return Db::all(
            "SELECT p.user_id, p.max_distance_km AS their_max, $distSql AS dist,
                    EXISTS (SELECT 1 FROM swipes s2 WHERE s2.swiper_id = p.user_id AND s2.target_id = :me5 AND s2.action = 'superlike') AS superliked_me
               FROM profiles p
               JOIN users u ON u.id = p.user_id AND u.is_active = 1 AND u.role = 'user'
              WHERE p.user_id <> :me
                AND p.is_paused = 0
                AND p.onboarded_at IS NOT NULL
                AND (:want = 'everyone' OR p.gender = :want2)
                AND (p.interested_in = 'everyone' OR p.interested_in = :mygender)
                AND TIMESTAMPDIFF(YEAR, p.birth_date, CURDATE()) BETWEEN :minage AND :maxage
                AND :myage BETWEEN p.min_age AND p.max_age
                AND NOT EXISTS (SELECT 1 FROM swipes s WHERE s.swiper_id = :me2 AND s.target_id = p.user_id AND s.action <> 'skip')
                AND NOT EXISTS (SELECT 1 FROM blocks b
                                 WHERE (b.blocker_id = :me3 AND b.blocked_id = p.user_id)
                                    OR (b.blocker_id = p.user_id AND b.blocked_id = :me4))
                $extra
              $having
              ORDER BY superliked_me DESC,
                       (p.boost_until IS NOT NULL AND p.boost_until > NOW()) DESC,
                       EXISTS (SELECT 1 FROM photos ph WHERE ph.user_id = p.user_id) DESC,
                       dist IS NULL, ROUND(dist / 10),
                       u.last_active_at DESC, p.user_id DESC
              LIMIT 20",
            $params
        );
    }

    /** Every other visible member with what I did to them — used to explain an empty Discover. */
    public static function discoverEveryone(int $uid): array
    {
        return Db::all(
            "SELECT p.gender, p.interested_in, TIMESTAMPDIFF(YEAR, p.birth_date, CURDATE()) AS age, p.min_age, p.max_age,
                    (SELECT s.action FROM swipes s WHERE s.swiper_id = ? AND s.target_id = p.user_id AND s.action <> 'skip') AS swiped
               FROM profiles p
               JOIN users u ON u.id = p.user_id AND u.is_active = 1 AND u.role = 'user'
              WHERE p.user_id <> ? AND p.is_paused = 0 AND p.onboarded_at IS NOT NULL
                AND NOT EXISTS (SELECT 1 FROM blocks b WHERE (b.blocker_id = ? AND b.blocked_id = p.user_id)
                                                        OR (b.blocker_id = p.user_id AND b.blocked_id = ?))",
            [$uid, $uid, $uid, $uid]
        );
    }

    // ---- export / admin ----

    public static function exportFor(int $uid): ?array
    {
        return Db::one('SELECT * FROM profiles WHERE user_id = ?', [$uid]);
    }

    public static function adminRow(int $uid): ?array
    {
        return Db::one(
            'SELECT display_name, birth_date, gender, interested_in, city, bio, interests, occupation FROM profiles WHERE user_id = ?',
            [$uid]
        );
    }
}

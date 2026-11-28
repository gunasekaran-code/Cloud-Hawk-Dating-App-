<?php
declare(strict_types=1);

namespace App\Controllers;

use App\{Auth, Http, HttpException, Validator};
use App\Models\{Block, Profile, Purchase, SavedProfile};

final class ProfileController
{
    private const GOALS = ['long_term', 'short_term', 'marriage', 'friendship', 'not_sure'];
    private const HABITS = ['never', 'socially', 'often'];
    private const KIDS   = ['have', 'want', 'dont_want', 'not_sure'];
    private const SPORT  = ['never', 'sometimes', 'regularly'];
    private const FOOD   = ['veg', 'non_veg', 'eggetarian', 'vegan', 'jain'];
    private const MAX_TEASERS = 3;
    private const MAX_PLACES  = 10;

    /** Own profile (includes private fields like email and preferences). */
    public static function loadOwn(int $uid): array
    {
        $row = Profile::ownRow($uid);
        if (!$row) {
            throw new HttpException(404, 'Profile not found');
        }
        $out = self::shape($row, true);
        $out['email']          = $row['email'];
        $out['onboarding_step'] = (int) $row['onboarding_step'];
        $out['full_name']      = $row['full_name'];
        $out['phone']          = $row['phone'];
        $out['language']       = $row['language'];
        $out['haptics']        = (bool) $row['haptics'];
        $out['show_online']    = (bool) $row['show_online'];
        $out['notify_messages'] = (bool) $row['notify_messages'];
        $out['onboarded']      = $row['onboarded_at'] !== null;
        $out['birth_date']     = $row['birth_date'];
        $out['email_verified'] = $row['email_verified_at'] !== null;
        $out['interested_in']  = $row['interested_in'];
        $out['min_age']        = (int) $row['min_age'];
        $out['max_age']        = (int) $row['max_age'];
        $out['is_paused']      = (bool) $row['is_paused'];
        $out['max_distance_km'] = (int) $row['max_distance_km'];
        $out['has_location']   = (bool) $row['has_location'];
        $out['email_notifications'] = (bool) $row['email_notifications'];
        $out['verification_status'] = $out['is_verified'] ? 'approved' : $row['verification_status'];
        $out['completeness']   = self::completeness($out);
        $out['superlikes_left'] = DiscoverController::superlikesLeft($uid);
        $w = Purchase::wallet($uid);
        $out['superlike_credits']  = $w['superlike_credits'];
        $out['boost_credits']      = $w['boost_credits'];
        $out['boost_seconds_left'] = $w['boost_seconds_left'];
        return $out;
    }

    /**
     * Public profile: never exposes email, birth date, preferences or location.
     * With $viewerId, includes a rounded distance from the viewer.
     */
    public static function loadPublic(int $uid, ?int $viewerId = null): ?array
    {
        $row = Profile::publicRow($uid);
        if (!$row) return null;
        $out = self::shape($row);
        $out['distance_km'] = $viewerId !== null && $viewerId !== $uid
            ? LocationController::label(LocationController::between($viewerId, $uid))
            : null;
        // only the viewer's own bookmark - nobody can see who saved them
        $out['is_saved'] = $viewerId !== null && $viewerId !== $uid && SavedProfile::has($viewerId, $uid);
        return $out;
    }

    /** $own = the member's own profile: always includes gender, even when hidden from others. */
    private static function shape(array $r, bool $own = false): array
    {
        $uid = (int) $r['id'];
        $showGender = $own || (int) $r['show_gender'] === 1;
        return [
            'id'                => $uid,
            'display_name'      => $r['display_name'],
            'age'               => $r['birth_date'] !== null ? self::age($r['birth_date']) : null,
            'gender'            => $showGender ? $r['gender'] : null,
            'gender_identity'   => $showGender ? $r['gender_identity'] : null,
            'show_gender'       => (bool) $r['show_gender'],
            'height_unit'       => $r['height_unit'],
            'city'              => $r['city'],
            'bio'               => $r['bio'],
            'interests'         => $r['interests'],
            'occupation'        => $r['occupation'],
            'relationship_goal' => $r['relationship_goal'],
            'height_cm'         => $r['height_cm'] !== null ? (int) $r['height_cm'] : null,
            'education'         => $r['education'],
            'languages'         => $r['languages'],
            'drinking'          => $r['drinking'],
            'smoking'           => $r['smoking'],
            'is_verified'       => (bool) $r['is_verified'],
            'last_active'       => ($own || (int) $r['show_online'] === 1) ? self::activity($r['last_active_at']) : null,
            'photos'            => PhotoController::listFor($uid),
            'teasers'           => self::decodeTeasers($r['teasers'] ?? null),
            'places'            => $r['places'] ?? null,
            'kids'              => $r['kids'] ?? null,
            'sport'             => $r['sport'] ?? null,
            'food_habits'       => $r['food_habits'] ?? null,
            // the ?v= changes after every new recording so the browser never plays an old cached one
            'voice'             => !empty($r['has_voice'])
                ? ['url' => 'api/users/' . $uid . '/voice?v=' . strtotime((string) $r['voice_at']), 'seconds' => (int) $r['voice_seconds']]
                : null,
        ];
    }

    /** @return list<array{q: string, a: string}> */
    private static function decodeTeasers(?string $json): array
    {
        $list = $json ? json_decode($json, true) : null;
        if (!is_array($list)) return [];
        $out = [];
        foreach ($list as $t) {
            if (is_array($t) && is_string($t['q'] ?? null) && is_string($t['a'] ?? null)) $out[] = ['q' => $t['q'], 'a' => $t['a']];
        }
        return array_slice($out, 0, self::MAX_TEASERS);
    }

    /** Checks the teasers from the editor; returns JSON (or null when there are none). */
    private static function cleanTeasers(mixed $list): ?string
    {
        if ($list === null || $list === '') return null;
        if (!is_array($list) || count($list) > self::MAX_TEASERS) {
            throw new HttpException(422, 'You can add up to ' . self::MAX_TEASERS . ' teasers', ['teasers' => 'Too many']);
        }
        $out = [];
        foreach ($list as $t) {
            $q = is_array($t) && is_string($t['q'] ?? null) ? trim($t['q']) : '';
            $a = is_array($t) && is_string($t['a'] ?? null) ? trim(preg_replace('/\s+/u', ' ', $t['a']) ?? '') : '';
            if ($q === '' || $a === '') continue;
            if (mb_strlen($q) > 80 || mb_strlen($a) > 160) {
                throw new HttpException(422, 'A teaser answer can be up to 160 characters', ['teasers' => 'Too long']);
            }
            $out[] = ['q' => $q, 'a' => $a];
        }
        return $out ? json_encode($out, JSON_UNESCAPED_UNICODE) : null;
    }

    /** "KFC, Café Coffee Day" → trimmed, de-duplicated, max 10 places of 40 chars. */
    private static function cleanPlaces(mixed $s): ?string
    {
        if (!is_string($s)) return null;
        $seen = [];
        foreach (explode(',', $s) as $p) {
            $p = trim(preg_replace('/[\x00-\x1F\x7F]/u', '', $p) ?? '');
            if ($p === '') continue;
            if (mb_strlen($p) > 40) throw new HttpException(422, 'Each place can be up to 40 characters', ['places' => 'Too long']);
            $seen[mb_strtolower($p)] ??= $p;
        }
        if (count($seen) > self::MAX_PLACES) {
            throw new HttpException(422, 'You can add up to ' . self::MAX_PLACES . ' places', ['places' => 'Too many']);
        }
        return $seen ? implode(', ', $seen) : null;
    }

    /** Coarse activity status (no exact timestamps, for privacy). */
    private static function activity(?string $ts): ?string
    {
        if ($ts === null) return null;
        $mins = (time() - strtotime($ts)) / 60;
        return match (true) {
            $mins < 5         => 'online',
            $mins < 60        => 'recently',
            $mins < 60 * 24   => 'today',
            $mins < 60 * 24 * 7 => 'this_week',
            default           => null,
        };
    }

    /** 0-100: how complete the profile is (shown as a progress bar). */
    private static function completeness(array $p): int
    {
        $checks = [
            count($p['photos']) >= 1, count($p['photos']) >= 3,
            !empty($p['bio']) && mb_strlen($p['bio']) >= 30,
            !empty($p['interests']), !empty($p['city']), !empty($p['occupation']),
            !empty($p['relationship_goal']), !empty($p['height_cm']), !empty($p['education']),
            !empty($p['languages']), !empty($p['drinking']), !empty($p['smoking']),
            !empty($p['teasers']), $p['voice'] !== null,
        ];
        return (int) round(100 * count(array_filter($checks)) / count($checks));
    }

    public static function age(string $birthDate): int
    {
        return (new \DateTimeImmutable($birthDate))->diff(new \DateTimeImmutable('today'))->y;
    }

    public static function isBlockedEitherWay(int $a, int $b): bool
    {
        return Block::eitherWay($a, $b);
    }

    public static function update(): void
    {
        $uid = Auth::require();
        $body = Http::body();
        // Empty strings for optional choice fields mean "not set"
        foreach (['relationship_goal', 'drinking', 'smoking', 'height_cm', 'kids', 'sport', 'food_habits'] as $f) {
            if (($body[$f] ?? null) === '') $body[$f] = null;
        }
        if (!isset($body['max_distance_km'])) {
            $body['max_distance_km'] = Profile::maxDistance($uid);
        }

        // Gender identity (same choices as onboarding step 3) decides the matching gender
        $identity = (string) ($body['gender_identity'] ?? '');
        if (!isset(OnboardingController::IDENTITIES[$identity])) {
            throw new HttpException(422, 'Please fix the highlighted fields', ['gender_identity' => 'Choose how you identify']);
        }
        $body['gender'] = OnboardingController::IDENTITIES[$identity];
        $body['height_unit'] = ($body['height_unit'] ?? 'cm') === 'ft' ? 'ft' : 'cm';

        $v = (new Validator($body))
            ->string('display_name', 2, 50)
            ->enum('gender', ['male', 'female', 'other'])
            ->enum('interested_in', ['male', 'female', 'everyone'])
            ->int('min_age', 18, 99)
            ->int('max_age', 18, 99)
            ->int('max_distance_km', 1, 500)
            ->string('city', 0, 80, false)
            ->string('bio', 0, 500, false)
            ->string('interests', 0, 500, false)
            ->string('occupation', 0, 80, false)
            ->string('education', 0, 80, false)
            ->string('languages', 0, 120, false);
        if (($body['relationship_goal'] ?? null) !== null) $v->enum('relationship_goal', self::GOALS);
        if (($body['drinking'] ?? null) !== null)          $v->enum('drinking', self::HABITS);
        if (($body['smoking'] ?? null) !== null)           $v->enum('smoking', self::HABITS);
        if (($body['height_cm'] ?? null) !== null)         $v->int('height_cm', 120, 230);
        if (($body['kids'] ?? null) !== null)              $v->enum('kids', self::KIDS);
        if (($body['sport'] ?? null) !== null)             $v->enum('sport', self::SPORT);
        if (($body['food_habits'] ?? null) !== null)       $v->enum('food_habits', self::FOOD);
        $in = $v->validate();

        // Older clients don't send these: keep what is stored
        $own = Profile::ownRow($uid);
        $teasers = array_key_exists('teasers', $body) ? self::cleanTeasers($body['teasers'])
            : (($t = self::decodeTeasers($own['teasers'] ?? null)) ? json_encode($t, JSON_UNESCAPED_UNICODE) : null);
        $places = array_key_exists('places', $body) ? self::cleanPlaces($body['places']) : ($own['places'] ?? null);
        $keep = fn(string $k) => array_key_exists($k, $body) ? ($in[$k] ?? null) : ($own[$k] ?? null);

        if (!preg_match("/^[\p{L}\p{M} .'-]+$/u", $in['display_name'])) {
            throw new HttpException(422, 'Please fix the highlighted fields', ['display_name' => 'Use letters only']);
        }
        if ($in['min_age'] > $in['max_age']) {
            throw new HttpException(422, 'Please fix the highlighted fields', ['min_age' => 'Min age must be below max age']);
        }

        Profile::update($uid, [
            'display_name' => $in['display_name'], 'gender' => $in['gender'], 'interested_in' => $in['interested_in'],
            'min_age' => $in['min_age'], 'max_age' => $in['max_age'],
            'city' => $in['city'], 'bio' => $in['bio'], 'interests' => $in['interests'], 'occupation' => $in['occupation'],
            'education' => $in['education'], 'languages' => $in['languages'],
            'relationship_goal' => $in['relationship_goal'] ?? null, 'height_cm' => $in['height_cm'] ?? null,
            'drinking' => $in['drinking'] ?? null, 'smoking' => $in['smoking'] ?? null,
            'max_distance_km' => $in['max_distance_km'],
            'gender_identity' => $identity, 'show_gender' => !empty($body['show_gender']) ? 1 : 0, 'height_unit' => $body['height_unit'],
            'teasers' => $teasers, 'places' => $places,
            'kids' => $keep('kids'), 'sport' => $keep('sport'), 'food_habits' => $keep('food_habits'),
        ]);
        Http::json(['user' => self::loadOwn($uid)]);
    }

    /** View someone else's profile. Blocked users get a 404 (no information leak). */
    public static function show(int $targetId): void
    {
        $uid = Auth::require();
        if ($targetId !== $uid && self::isBlockedEitherWay($uid, $targetId)) {
            throw new HttpException(404, 'Profile not found');
        }
        $p = self::loadPublic($targetId, $uid);
        if (!$p) throw new HttpException(404, 'Profile not found');
        Http::json(['profile' => $p]);
    }
}

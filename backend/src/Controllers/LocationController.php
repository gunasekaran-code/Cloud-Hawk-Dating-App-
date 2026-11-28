<?php
declare(strict_types=1);

namespace App\Controllers;

use App\{Auth, Http, HttpException};
use App\Models\Profile;

/**
 * Approximate location for distance matching.
 * Coordinates are ROUNDED to 2 decimals (~1 km) before saving; the exact
 * position never reaches the database and is never shown to anyone.
 */
final class LocationController
{
    public static function get(): void
    {
        $uid = Auth::require();
        $p = Profile::locationInfo($uid);
        Http::json(['has_location' => (bool) $p['has_location'], 'max_distance_km' => (int) $p['max_distance_km']]);
    }

    public static function update(): void
    {
        $uid = Auth::require();
        $b = Http::body();
        $lat = $b['lat'] ?? null;
        $lng = $b['lng'] ?? null;
        if (!is_int($lat) && !is_float($lat) || !is_int($lng) && !is_float($lng)
            || $lat < -90 || $lat > 90 || $lng < -180 || $lng > 180) {
            throw new HttpException(422, 'Invalid location');
        }
        Profile::setLocation($uid, (float) $lat, (float) $lng);
        // "Choose my city instead": also fill the profile's city if the member picked one
        $city = $b['city'] ?? null;
        if (is_string($city) && ($city = trim($city)) !== '' && mb_strlen($city) <= 80 && preg_match("/^[\p{L}\p{M} .()'-]+$/u", $city)) {
            Profile::setCity($uid, $city);
        }
        Http::json(['user' => ProfileController::loadOwn($uid)]);
    }

    /**
     * GET /location/nearby?km=25 — members around me, closest first.
     * Only people I'd want to meet (my "Show me" setting), who are visible, onboarded,
     * not blocked either way, and have shared a location. Distances are rounded —
     * nobody's exact position is ever returned.
     */
    public static function nearby(): void
    {
        $uid = Auth::require();
        $me = Profile::nearbyMe($uid);
        if ($me['lat'] === null) {
            throw new HttpException(409, 'Share your location first');
        }
        $km = isset($_GET['km']) && ctype_digit((string) $_GET['km'])
            ? max(1, min(500, (int) $_GET['km'])) : (int) $me['max_distance_km'];

        $out = [];
        foreach (Profile::nearby($uid, $me, $km) as $r) {
            if ($p = ProfileController::loadPublic((int) $r['user_id'], $uid)) {
                $p['distance_km'] = self::label((float) $r['dist']);
                $out[] = $p;
            }
        }
        Http::json(['km' => $km, 'count' => count($out), 'profiles' => $out]);
    }

    public static function clear(): void
    {
        $uid = Auth::require();
        Profile::clearLocation($uid);
        Http::json(['user' => ProfileController::loadOwn($uid)]);
    }

    /** Distance in km between two users, or null if either has no location. */
    public static function between(int $a, int $b): ?float
    {
        return Profile::distanceBetween($a, $b);
    }

    /** What other people see: a rounded distance, never precise. */
    public static function label(?float $km): ?int
    {
        if ($km === null) return null;
        if ($km < 2) return 1;                       // shown as "less than 2 km"
        if ($km < 10) return (int) round($km);
        return (int) (round($km / 5) * 5);           // 10, 15, 20 ...
    }
}

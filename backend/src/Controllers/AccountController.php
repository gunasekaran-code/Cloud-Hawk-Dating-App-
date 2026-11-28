<?php
declare(strict_types=1);

namespace App\Controllers;

use App\{Auth, Http, HttpException, Validator};
use App\Models\{Block, Matches, Message, Photo, Profile, Purchase, Report, SavedProfile, Swipe, User};

final class AccountController
{
    /** Hide / show my profile in Discover (matches and chats keep working). */
    public static function pause(): void
    {
        $uid = Auth::require();
        $paused = Http::body()['paused'] ?? null;
        if (!is_bool($paused)) {
            throw new HttpException(422, 'paused must be true or false');
        }
        Profile::setPaused($uid, $paused);
        Http::json(['user' => ProfileController::loadOwn($uid)]);
    }

    /** Turn "new match" emails on/off. */
    public static function notifications(): void
    {
        $uid = Auth::require();
        $on = Http::body()['email'] ?? null;
        if (!is_bool($on)) {
            throw new HttpException(422, 'email must be true or false');
        }
        User::setEmailNotifications($uid, $on);
        Http::json(['user' => ProfileController::loadOwn($uid)]);
    }

    public const LANGUAGES = ['auto', 'en'];

    /**
     * PUT /account/settings — change any of the simple settings at once.
     * Body: any subset of {haptics, show_online, notify_messages, notify_matches (bool), language}.
     */
    public static function settings(): void
    {
        $uid = Auth::require();
        $body = Http::body();
        $bools = ['haptics' => 'haptics', 'show_online' => 'show_online', 'notify_messages' => 'notify_messages', 'notify_matches' => 'email_notifications'];
        $cols = [];
        foreach ($bools as $key => $col) {
            if (!array_key_exists($key, $body)) continue;
            if (!is_bool($body[$key])) throw new HttpException(422, "$key must be true or false");
            $cols[$col] = $body[$key] ? 1 : 0;
        }
        if (array_key_exists('language', $body)) {
            if (!in_array($body['language'], self::LANGUAGES, true)) throw new HttpException(422, 'Unsupported language');
            $cols['language'] = $body['language'];
        }
        if (!$cols) throw new HttpException(422, 'Nothing to update');
        User::updateColumns($uid, $cols);
        Http::json(['user' => ProfileController::loadOwn($uid)]);
    }

    /** PUT /account/personal — full name (private) and phone number (private). */
    public static function personal(): void
    {
        $uid = Auth::require();
        $body = Http::body();
        if (($body['phone'] ?? '') === '') $body['phone'] = null;
        $in = (new Validator($body))->string('full_name', 2, 100)->validate();
        if (!preg_match("/^[\p{L}\p{M} .'-]+$/u", $in['full_name'])) {
            throw new HttpException(422, 'Please fix the highlighted fields', ['full_name' => 'Use letters only']);
        }
        $phone = null;
        if ($body['phone'] !== null) {
            $phone = preg_replace('/[\s()-]/', '', (string) $body['phone']);
            if (!preg_match('/^\+?\d{7,15}$/', $phone)) {
                throw new HttpException(422, 'Please fix the highlighted fields', ['phone' => 'Enter a valid phone number, e.g. +91 98765 43210']);
            }
        }
        User::setPersonal($uid, $in['full_name'], $phone);
        Http::json(['user' => ProfileController::loadOwn($uid)]);
    }

    /** PUT /account/preferences — who to show me in Discover. */
    public static function preferences(): void
    {
        $uid = Auth::require();
        $in = (new Validator(Http::body()))
            ->enum('interested_in', ['male', 'female', 'everyone'])
            ->int('min_age', 18, 99)
            ->int('max_age', 18, 99)
            ->int('max_distance_km', 1, 500)
            ->validate();
        if ($in['min_age'] > $in['max_age']) {
            throw new HttpException(422, 'Please fix the highlighted fields', ['min_age' => 'Min age must be below max age']);
        }
        Profile::setPreferences($uid, $in['interested_in'], $in['min_age'], $in['max_age'], $in['max_distance_km']);
        Http::json(['user' => ProfileController::loadOwn($uid)]);
    }

    /** "Download my data": everything we store about the user, as a JSON file. */
    public static function export(): void
    {
        $uid = Auth::require();
        $data = [
            'exported_at'           => date('c'),
            'account'               => User::exportAccount($uid),
            'profile'               => Profile::exportFor($uid),
            'photos'                => Photo::exportFor($uid),
            'likes_and_passes_sent' => Swipe::exportFor($uid),
            'matches'               => Matches::exportFor($uid),
            'messages'              => Message::exportFor($uid),
            'blocked_users'         => Block::exportFor($uid),
            'saved_profiles'        => SavedProfile::exportFor($uid),
            'purchases'             => Purchase::exportFor($uid),
            'reports_made'          => Report::exportFor($uid),
        ];
        header('Content-Disposition: attachment; filename="amour-my-data.json"');
        Http::json($data);
    }
}

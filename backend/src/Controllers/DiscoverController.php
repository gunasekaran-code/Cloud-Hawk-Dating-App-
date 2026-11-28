<?php
declare(strict_types=1);

namespace App\Controllers;

use App\{Auth, Http, HttpException, Mailer, Validator};
use App\Models\{Block, Matches, Message, Profile, Purchase, Setting, Swipe, User};

final class DiscoverController
{
    private const GOALS = ['long_term', 'short_term', 'marriage', 'friendship', 'not_sure'];

    /**
     * Candidates that match BOTH users' gender and age preferences.
     * Optional filters (query string): goal, city, photos=1, verified=1, distance=<km>
     */
    public static function list(): void
    {
        $uid = Auth::require();
        $me = Profile::discoverMe($uid);
        if ($me['onboarded_at'] === null) {
            throw new HttpException(403, 'Please finish setting up your profile first');
        }
        $myAge = ProfileController::age($me['birth_date']);

        $goal = $_GET['goal'] ?? '';
        $filters = [
            'goal'     => is_string($goal) && in_array($goal, self::GOALS, true) ? $goal : null,
            'city'     => is_string($_GET['city'] ?? null) ? mb_substr(trim($_GET['city']), 0, 80) : '',
            'photos'   => ($_GET['photos'] ?? '') === '1',
            'verified' => ($_GET['verified'] ?? '') === '1',
            'distance' => isset($_GET['distance']) && ctype_digit((string) $_GET['distance'])
                ? max(1, min(500, (int) $_GET['distance'])) : null,
        ];

        $out = [];
        foreach (Profile::discoverCandidates($uid, $me, $myAge, $filters) as $r) {
            if ($p = ProfileController::loadPublic((int) $r['user_id'], $uid)) {
                $p['superliked_me'] = (bool) $r['superliked_me'];
                $out[] = $p;
            }
        }
        Http::json([
            'profiles' => $out,
            'superlikes_left' => self::superlikesLeft($uid),
            'why_empty' => $out ? null : self::whyEmpty($uid, $me, $myAge),
        ]);
    }

    /**
     * Discover is empty: explain why, so the member knows what to change.
     * Counts the other visible members by the FIRST rule that hides them (counts only, no names).
     */
    private static function whyEmpty(int $uid, array $me, int $myAge): array
    {
        $rows = Profile::discoverEveryone($uid);
        $c = ['total' => count($rows), 'not_your_preference' => 0, 'not_looking_for_you' => 0, 'age_range' => 0,
              'already_liked' => 0, 'already_passed' => 0, 'other_filters' => 0];
        foreach ($rows as $r) {
            if ($me['interested_in'] !== 'everyone' && $r['gender'] !== $me['interested_in']) $c['not_your_preference']++;
            elseif ($r['interested_in'] !== 'everyone' && $r['interested_in'] !== $me['gender']) $c['not_looking_for_you']++;
            elseif ((int) $r['age'] < (int) $me['min_age'] || (int) $r['age'] > (int) $me['max_age'] || $myAge < (int) $r['min_age'] || $myAge > (int) $r['max_age']) $c['age_range']++;
            elseif ($r['swiped'] === 'pass') $c['already_passed']++;
            elseif ($r['swiped'] !== null) $c['already_liked']++;
            else $c['other_filters']++;                         // distance or the Filters panel
        }
        return $c;
    }

    /** Super Likes I can still send today (the daily limit is an admin setting). */
    public static function superlikesLeft(int $uid): int
    {
        return self::freeSuperlikesLeft($uid) + Purchase::wallet($uid)['superlike_credits'];
    }

    /** Free ones still left today; bought Super Likes are only used once these run out. */
    private static function freeSuperlikesLeft(int $uid): int
    {
        return max(0, Setting::int('superlikes_per_day') - Swipe::superlikesUsedToday($uid));
    }

    /**
     * Like, super like, pass or skip. A mutual (super) like creates a match.
     * 'skip' = "Pass" on the Likes page: removes them from "Likes you" but keeps them in Discover.
     */
    public static function swipe(): void
    {
        $uid = Auth::require();
        $in = (new Validator(Http::body()))
            ->int('target_id', 1, PHP_INT_MAX)
            ->enum('action', ['like', 'pass', 'superlike', 'skip'])
            ->validate();
        $target = $in['target_id'];

        if ($target === $uid) throw new HttpException(422, 'You cannot like yourself');
        if (!User::isActiveMember($target) || Block::eitherWay($uid, $target)) {
            throw new HttpException(404, 'Profile not found');
        }
        $previous = Swipe::previous($uid, $target);
        if (in_array($previous, ['like', 'superlike'], true) && $in['action'] !== 'superlike') {
            throw new HttpException(409, 'You already liked this person');
        }
        if ($in['action'] === 'superlike') {
            if ($previous === 'superlike') {
                throw new HttpException(409, 'You already super liked this person');
            }
            if (self::freeSuperlikesLeft($uid) <= 0 && !Purchase::useSuperlikeCredit($uid)) {
                throw new HttpException(429, 'You have used all your Super Likes for today. Get more from My profile, or come back tomorrow!');
            }
        }

        Swipe::save($uid, $target, $in['action']);

        $match = null;
        if (in_array($in['action'], ['like', 'superlike'], true) && Swipe::likes($target, $uid)) {
            $matchId = Matches::createOrActivate($uid, $target);
            $match = ['id' => $matchId, 'profile' => ProfileController::loadPublic($target, $uid)];
            self::emailNewMatch($target, $uid, $matchId);
        }
        Http::json(['matched' => $match !== null, 'match' => $match, 'superlikes_left' => self::superlikesLeft($uid)]);
    }

    /** Tell the other person about the match by email, unless they are online right now or opted out. */
    private static function emailNewMatch(int $toUserId, int $fromUserId, int $matchId): void
    {
        $to = User::matchMailInfo($toUserId);
        if (!$to || !(int) $to['email_notifications'] || (int) $to['online'] || $to['email_verified_at'] === null) {
            return;
        }
        $fromName = Profile::displayName($fromUserId);
        Mailer::send($to['email'], "You have a new match! 💞",
            "Hi {$to['display_name']},\n\nGood news - you and {$fromName} like each other on Amour. " .
            "Why not say hello?\n\nYou can turn off these emails in Settings.",
            APP_CONFIG['app_url'] . '/chat/' . $matchId, 'Send a message');
    }

    /**
     * POST /swipe/reset-passes — "See passed profiles again": forget my passes so those
     * people show up in Discover again. Likes / super likes are kept.
     */
    public static function resetPasses(): void
    {
        $uid = Auth::require();
        Http::json(['ok' => true, 'reset' => Swipe::forgetPasses($uid)]);
    }

    /** Rewind: undo your most recent PASS (likes can't be undone once sent). */
    public static function undo(): void
    {
        $uid = Auth::require();
        $last = Swipe::last($uid);
        if (!$last || $last['action'] !== 'pass') {
            throw new HttpException(422, 'Only your last pass can be undone');
        }
        Swipe::delete($uid, (int) $last['target_id']);
        Http::json(['profile' => ProfileController::loadPublic((int) $last['target_id'], $uid)]);
    }

    /** "Likes You": people who liked me that I haven't answered yet. */
    public static function likes(): void
    {
        $uid = Auth::require();
        $out = [];
        foreach (Swipe::likesYou($uid) as $r) {
            if ($p = ProfileController::loadPublic((int) $r['swiper_id'], $uid)) {
                $p['superliked_me'] = $r['action'] === 'superlike';
                $out[] = $p;
            }
        }
        Http::json(['profiles' => $out]);
    }

    /** Badge counts for the navbar. */
    public static function notifications(): void
    {
        $uid = Auth::require();
        Http::json([
            'unread_messages' => Message::unreadCount($uid),
            'likes'           => Swipe::likesYouCount($uid),
        ]);
    }
}

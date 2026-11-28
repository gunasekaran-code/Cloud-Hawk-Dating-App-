<?php
declare(strict_types=1);

namespace App\Controllers;

use App\{Auth, Http, HttpException, Validator};
use App\Models\{Photo, Profile, User};

/**
 * 10-step onboarding after sign-up. Every step is saved immediately, so a member
 * who closes the page continues exactly where they stopped.
 *
 *  1 first name · 2 birth date · 3 gender identity (+ show on profile) · 4 who to meet
 *  5 height · 6 education · 7 looking for · 8 interests (5-10) · 9 photos (min 2) · 10 preview + finish
 */
final class OnboardingController
{
    public const STEPS = 10;

    /** Label shown to the member => gender used for matching. */
    public const IDENTITIES = [
        'Woman' => 'female', 'Man' => 'male', 'Non-binary' => 'other',
        'Agender' => 'other', 'Bigender' => 'other', 'Genderfluid' => 'other', 'Genderqueer' => 'other',
        'Intersex' => 'other', 'Transgender woman' => 'female', 'Transgender man' => 'male',
        'Two-spirit' => 'other', 'Questioning' => 'other', 'Another identity' => 'other',
    ];

    public const EDUCATION = [
        'High school', 'Trade / technical school', 'In college', "Bachelor's degree",
        'In grad school', "Master's degree", 'Doctorate', 'Prefer not to say',
    ];

    private const GOALS = ['long_term', 'short_term', 'marriage', 'friendship', 'not_sure'];
    private const MIN_INTERESTS = 5;
    private const MAX_INTERESTS = 10;
    private const MIN_PHOTOS = 2;

    private static function requireVerified(): int
    {
        $uid = Auth::require();
        if (!User::isEmailVerified($uid)) {
            throw new HttpException(403, 'Please confirm your email first');
        }
        return $uid;
    }

    /** PUT /onboarding  body: {step: 1-9, ...fields of that step} */
    public static function save(): void
    {
        $uid = self::requireVerified();
        $body = Http::body();
        $step = (int) ($body['step'] ?? 0);

        switch ($step) {
            case 1:
                $in = (new Validator($body))->string('display_name', 2, 50)->validate();
                if (!preg_match("/^[\p{L}\p{M} .'-]+$/u", $in['display_name'])) {
                    throw new HttpException(422, 'Please use letters only', ['display_name' => 'Use letters only']);
                }
                self::set($uid, $step, ['display_name' => $in['display_name']]);
                break;

            case 2:
                $in = (new Validator($body))->adultBirthDate('birth_date')->validate();
                self::set($uid, $step, ['birth_date' => $in['birth_date']]);
                break;

            case 3:
                $identity = (string) ($body['gender_identity'] ?? '');
                if (!isset(self::IDENTITIES[$identity])) {
                    throw new HttpException(422, 'Please choose an option', ['gender_identity' => 'Invalid choice']);
                }
                self::set($uid, $step, [
                    'gender_identity' => $identity,
                    'gender'          => self::IDENTITIES[$identity],
                    'show_gender'     => !empty($body['show_gender']) ? 1 : 0,
                ]);
                break;

            case 4:
                $in = (new Validator($body))->enum('interested_in', ['male', 'female', 'everyone'])->validate();
                self::set($uid, $step, ['interested_in' => $in['interested_in']]);
                break;

            case 5:
                $in = (new Validator($body))->int('height_cm', 120, 230)->enum('height_unit', ['cm', 'ft'])->validate();
                self::set($uid, $step, ['height_cm' => $in['height_cm'], 'height_unit' => $in['height_unit']]);
                break;

            case 6:
                $in = (new Validator($body))->enum('education', self::EDUCATION)->validate();
                self::set($uid, $step, ['education' => $in['education']]);
                break;

            case 7:
                $in = (new Validator($body))->enum('relationship_goal', self::GOALS)->validate();
                self::set($uid, $step, ['relationship_goal' => $in['relationship_goal']]);
                break;

            case 8:
                self::set($uid, $step, ['interests' => self::cleanInterests($body['interests'] ?? null)]);
                break;

            case 9:
                if (Photo::count($uid) < self::MIN_PHOTOS) {
                    throw new HttpException(422, 'Add at least 2 main photos to continue');
                }
                self::set($uid, $step, []);
                break;

            default:
                throw new HttpException(422, 'Unknown step');
        }
        Http::json(['user' => ProfileController::loadOwn($uid)]);
    }

    /** POST /onboarding/complete — checks every step is done, then the profile goes live. */
    public static function complete(): void
    {
        $uid = self::requireVerified();
        $p = Profile::onboardingFields($uid);
        $photos = Photo::count($uid);
        $interests = array_filter(explode(',', (string) $p['interests']));

        $missing = match (true) {
            empty($p['display_name'])      => 1,
            empty($p['birth_date'])        => 2,
            empty($p['gender_identity'])   => 3,
            empty($p['interested_in'])     => 4,
            empty($p['height_cm'])         => 5,
            empty($p['education'])         => 6,
            empty($p['relationship_goal']) => 7,
            count($interests) < self::MIN_INTERESTS => 8,
            $photos < self::MIN_PHOTOS     => 9,
            default                        => null,
        };
        if ($missing !== null) {
            throw new HttpException(422, "Please finish step $missing first", ['step' => (string) $missing]);
        }
        Profile::completeOnboarding($uid, self::STEPS);
        Http::json(['user' => ProfileController::loadOwn($uid)]);
    }

    /** Interests: 5-10 unique short labels, stored comma-separated. */
    private static function cleanInterests(mixed $raw): string
    {
        if (!is_array($raw)) {
            throw new HttpException(422, 'Choose at least 5 interests', ['interests' => 'Required']);
        }
        $out = [];
        foreach ($raw as $t) {
            if (!is_string($t)) continue;
            $t = trim($t);
            if ($t === '' || mb_strlen($t) > 30 || !preg_match("/^[\p{L}\p{M}\p{N} &'\/-]+$/u", $t)) {
                throw new HttpException(422, 'Invalid interest', ['interests' => 'Invalid interest']);
            }
            $out[mb_strtolower($t)] = $t;
        }
        $n = count($out);
        if ($n < self::MIN_INTERESTS) throw new HttpException(422, 'Choose at least 5 interests', ['interests' => 'Choose at least 5']);
        if ($n > self::MAX_INTERESTS) throw new HttpException(422, 'Choose at most 10 interests', ['interests' => 'At most 10']);
        return implode(', ', $out);
    }

    /** Saves the step's columns and remembers the furthest step. */
    private static function set(int $uid, int $step, array $cols): void
    {
        Profile::saveOnboardingStep($uid, $step, $cols);
    }
}

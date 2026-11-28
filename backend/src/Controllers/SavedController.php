<?php
declare(strict_types=1);

namespace App\Controllers;

use App\{Auth, Http, HttpException};
use App\Models\{SavedProfile, User};

/** "Saved" profiles: bookmark someone from Discover and come back to them later. */
final class SavedController
{
    public static function list(): void
    {
        $uid = Auth::require();
        $out = [];
        foreach (SavedProfile::listFor($uid) as $r) {
            if ($p = ProfileController::loadPublic((int) $r['target_id'], $uid)) {
                $p['saved_at'] = $r['created_at'];
                $out[] = $p;
            }
        }
        Http::json(['profiles' => $out]);
    }

    public static function save(int $targetId): void
    {
        $uid = Auth::require();
        if ($targetId === $uid) throw new HttpException(422, "You can't save your own profile");
        if (!User::isActiveMember($targetId) || ProfileController::isBlockedEitherWay($uid, $targetId)) {
            throw new HttpException(404, 'Profile not found');
        }
        if (!SavedProfile::has($uid, $targetId) && SavedProfile::count($uid) >= SavedProfile::MAX) {
            throw new HttpException(422, 'Your saved list is full (' . SavedProfile::MAX . '). Remove someone first.');
        }
        SavedProfile::add($uid, $targetId);
        Http::json(['saved' => true, 'count' => SavedProfile::count($uid)]);
    }

    public static function remove(int $targetId): void
    {
        $uid = Auth::require();
        SavedProfile::remove($uid, $targetId);
        Http::json(['saved' => false, 'count' => SavedProfile::count($uid)]);
    }
}

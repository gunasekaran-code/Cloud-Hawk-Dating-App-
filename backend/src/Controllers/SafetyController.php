<?php
declare(strict_types=1);

namespace App\Controllers;

use App\{Auth, Http, HttpException, RateLimiter, Validator};
use App\Models\{Block, Matches, Report, User};

final class SafetyController
{
    public static function block(): void
    {
        $uid = Auth::require();
        $in = (new Validator(Http::body()))->int('user_id', 1, PHP_INT_MAX)->validate();
        $target = $in['user_id'];
        if ($target === $uid) throw new HttpException(422, 'You cannot block yourself');
        if (!User::exists($target)) throw new HttpException(404, 'User not found');

        Block::add($uid, $target);
        Matches::deactivatePair($uid, $target);
        Http::json(['ok' => true]);
    }

    public static function unblock(int $target): void
    {
        $uid = Auth::require();
        Block::remove($uid, $target);
        Http::json(['ok' => true]);
    }

    public static function blocked(): void
    {
        $uid = Auth::require();
        Http::json(['blocked' => array_map(
            fn($r) => ['id' => (int) $r['id'], 'display_name' => $r['display_name']],
            Block::listBy($uid)
        )]);
    }

    public static function report(): void
    {
        $uid = Auth::require();
        RateLimiter::hit('report', (string) $uid);
        $in = (new Validator(Http::body()))
            ->int('user_id', 1, PHP_INT_MAX)
            ->enum('reason', ['fake', 'harassment', 'spam', 'inappropriate', 'underage', 'other'])
            ->string('details', 0, 500, false)
            ->validate();
        if ($in['user_id'] === $uid) throw new HttpException(422, 'You cannot report yourself');
        if (!User::exists($in['user_id'])) throw new HttpException(404, 'User not found');

        Report::create($uid, $in['user_id'], $in['reason'], $in['details']);
        Http::json(['ok' => true], 201);
    }
}

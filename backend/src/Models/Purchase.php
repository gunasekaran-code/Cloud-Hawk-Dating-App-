<?php
declare(strict_types=1);

namespace App\Models;

use App\Db;

/** Bought Super Likes / Boosts: the `purchases` log plus the credit columns on `profiles`. */
final class Purchase
{
    /** ['superlike_credits' => int, 'boost_credits' => int, 'boost_until' => ?string, 'boost_active' => bool] */
    public static function wallet(int $uid): array
    {
        $r = Db::one(
            'SELECT superlike_credits, boost_credits, boost_until, (boost_until IS NOT NULL AND boost_until > NOW()) AS active,
                    GREATEST(0, TIMESTAMPDIFF(SECOND, NOW(), boost_until)) AS secs_left
               FROM profiles WHERE user_id = ?', [$uid]);
        return [
            'superlike_credits' => (int) ($r['superlike_credits'] ?? 0),
            'boost_credits'     => (int) ($r['boost_credits'] ?? 0),
            'boost_active'      => (bool) ($r['active'] ?? false),
            'boost_seconds_left' => !empty($r['active']) ? (int) $r['secs_left'] : 0,
        ];
    }

    /** Records the purchase and adds the credits, in one transaction. */
    public static function buy(int $uid, string $product, int $quantity, int $amountPaise, string $status): void
    {
        $col = $product === 'boosts' ? 'boost_credits' : 'superlike_credits';
        $pdo = Db::pdo();
        $own = !$pdo->inTransaction();     // join a caller's transaction instead of nesting
        if ($own) $pdo->beginTransaction();
        try {
            Db::run('INSERT INTO purchases (user_id, product, quantity, amount_paise, status) VALUES (?, ?, ?, ?, ?)',
                [$uid, $product, $quantity, $amountPaise, $status]);
            Db::run("UPDATE profiles SET $col = $col + ? WHERE user_id = ?", [$quantity, $uid]);
            if ($own) $pdo->commit();
        } catch (\Throwable $e) {
            if ($own) $pdo->rollBack();
            throw $e;
        }
    }

    /** Uses one bought Super Like. False when there are none left. */
    public static function useSuperlikeCredit(int $uid): bool
    {
        return Db::run('UPDATE profiles SET superlike_credits = superlike_credits - 1 WHERE user_id = ? AND superlike_credits > 0', [$uid])
            ->rowCount() === 1;
    }

    /** Starts a Boost (uses one credit). False when there is no credit or a Boost is already running. */
    public static function startBoost(int $uid, int $hours): bool
    {
        return Db::run(
            'UPDATE profiles SET boost_credits = boost_credits - 1, boost_until = NOW() + INTERVAL ? HOUR
              WHERE user_id = ? AND boost_credits > 0 AND (boost_until IS NULL OR boost_until <= NOW())',
            [$hours, $uid]
        )->rowCount() === 1;
    }

    public static function exportFor(int $uid): array
    {
        return Db::all('SELECT product, quantity, amount_paise, status, created_at FROM purchases WHERE user_id = ?', [$uid]);
    }
}

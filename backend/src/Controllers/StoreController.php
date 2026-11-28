<?php
declare(strict_types=1);

namespace App\Controllers;

use App\{Auth, Http, HttpException, RateLimiter, Validator};
use App\Models\{Photo, Purchase};

/**
 * Super Like packs and Boosts.
 * There is no payment gateway yet: in store mode 'demo' a purchase is granted for free (and logged as 'demo');
 * in mode 'off' buying is refused. Connect a gateway (Razorpay etc.) before charging real money.
 */
final class StoreController
{
    private const PRODUCTS = ['superlikes', 'boosts'];

    /** GET /store — packs, prices and what I have. */
    public static function show(): void
    {
        $uid = Auth::require();
        Http::json(self::state($uid));
    }

    /** POST /store/purchase {product, quantity} */
    public static function purchase(): void
    {
        $uid = Auth::require();
        RateLimiter::hit('upload', 'store:' . $uid);
        $in = (new Validator(Http::body()))
            ->enum('product', self::PRODUCTS)
            ->int('quantity', 1, 1000)
            ->validate();
        $packs = APP_CONFIG['store'][$in['product']];
        if (!isset($packs[$in['quantity']])) throw new HttpException(422, 'That pack is not available');

        $mode = APP_CONFIG['store']['mode'] ?? 'off';
        if ($mode !== 'demo') {
            throw new HttpException(503, 'Payments are not available yet. Please try again later.');
        }
        Purchase::buy($uid, $in['product'], $in['quantity'], (int) $packs[$in['quantity']], 'demo');
        Http::json(self::state($uid) + ['user' => ProfileController::loadOwn($uid)]);
    }

    /** POST /boost — start a 24 h Boost with one Boost credit. */
    public static function boost(): void
    {
        $uid = Auth::require();
        $w = Purchase::wallet($uid);
        if ($w['boost_active']) throw new HttpException(409, 'Your Boost is already running');
        if ($w['boost_credits'] < 1) throw new HttpException(422, 'You have no Boosts left. Get a Boost first.');
        if (!Photo::hasAny($uid)) throw new HttpException(422, 'Add a photo before boosting, so people can see you');
        if (!Purchase::startBoost($uid, (int) APP_CONFIG['store']['boost_hours'])) {
            throw new HttpException(409, 'Could not start the Boost, please try again');
        }
        Http::json(self::state($uid) + ['user' => ProfileController::loadOwn($uid)]);
    }

    private static function state(int $uid): array
    {
        $packs = fn(array $p) => array_map(fn($q, $price) => ['quantity' => (int) $q, 'price_paise' => (int) $price], array_keys($p), $p);
        return [
            'mode'        => APP_CONFIG['store']['mode'] ?? 'off',
            'boost_hours' => (int) APP_CONFIG['store']['boost_hours'],
            'packs'       => ['superlikes' => $packs(APP_CONFIG['store']['superlikes']), 'boosts' => $packs(APP_CONFIG['store']['boosts'])],
            'wallet'      => Purchase::wallet($uid),
        ];
    }
}

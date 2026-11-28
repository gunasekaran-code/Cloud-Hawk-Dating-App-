<?php
declare(strict_types=1);

namespace App;

/**
 * Romance-scam / safety filter for chat messages.
 *
 *  money   - asking for money, payment apps, bank details, crypto, gift cards, investment pitches
 *  link    - web links (phishing / moving the chat elsewhere)
 *
 * Phone numbers, emails and other contact details are allowed (members may share them freely).
 *
 * Returns ['reason' => ..., 'matched' => text that triggered it] or null.
 */
final class MessageFilter
{
    private const MONEY = [
        '/\b(send|transfer|lend|loan|borrow|need|give)\b.{0,25}\b(money|cash|funds|amount|rs\.?|rupees|inr|dollars?|usd)\b/i',
        '/\b(upi|gpay|google ?pay|phone ?pe|paytm|bhim|paypal|western union|money ?gram|neft|imps|rtgs)\b/i',
        '/\b(bank (account|details)|account (no|number)|ifsc|swift code|routing number|debit card|credit card|cvv|otp)\b/i',
        '/\b(bitcoin|btc|crypto|usdt|binance|forex|trading (profit|platform)|investment (plan|opportunity)|double your money|guaranteed returns?)\b/i',
        '/\b(gift ?cards?|itunes card|steam card|amazon voucher|customs (fee|charges?)|parcel (fee|charges?)|courier (fee|charges?))\b/i',
        '/(₹|\brs\.?|\binr)\s?\d[\d,]{2,}|\b\d[\d,]{2,}\s?(rupees|rs\b|inr\b|dollars?|usd\b)/iu',
    ];

    private const LINK = [
        '/\bhttps?:\/\/\S+/i',
        '/\bwww\.\S+/i',
        '/\b[a-z0-9-]{2,}\.(com|in|net|org|xyz|io|me|link|ly|top|site|online|club|app)\b(\/\S*)?/i',
    ];

    public static function check(string $text): ?array
    {
        foreach (['money' => self::MONEY, 'link' => self::LINK] as $reason => $patterns) {
            foreach ($patterns as $re) {
                if (preg_match($re, $text, $m)) {
                    return ['reason' => $reason, 'matched' => mb_substr(trim($m[0]), 0, 100)];
                }
            }
        }
        return null;
    }
}

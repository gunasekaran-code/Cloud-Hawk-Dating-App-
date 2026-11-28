<?php
declare(strict_types=1);

namespace App;

/**
 * Detects abusive words in chat messages (list: config/badwords.php).
 *
 * Whole-word matching only, so innocent words that merely contain a bad word
 * (e.g. "class", "Scunthorpe") are not hit. Common tricks are undone first:
 *   "F.U.C.K" / "f u c k"  -> "fuck"   (single letters split by dots/spaces)
 *   "fuuuuck"              -> "fuck"   (repeated letters)
 *   "sh1t", "@ss", "$hit"  -> "shit"…  (look-alike digits/symbols)
 */
final class Profanity
{
    private const LEET = ['0' => 'o', '1' => 'i', '3' => 'e', '4' => 'a', '5' => 's', '7' => 't', '@' => 'a', '$' => 's', '!' => 'i'];
    private static ?string $regex = null;

    /** Returns the offending word as it appeared (normalised), or null if the text is clean. */
    public static function check(string $text): ?string
    {
        $re = self::regex();
        if ($re === null) return null;
        $norm = self::normalise($text);
        return preg_match($re, $norm, $m) ? trim($m[1]) : null;
    }

    private static function normalise(string $s): string
    {
        $s = mb_strtolower($s, 'UTF-8');
        // look-alike characters, only when they sit inside a word ("sh1t", "@ss") — keeps "100" or "a@b" alone
        $s = preg_replace_callback('/(?<=\p{L})[0-9@$!]+(?=\p{L})|(?<![\p{L}0-9])[@$](?=\p{L})/u',
            fn($m) => strtr($m[0], self::LEET), $s) ?? $s;
        // "f.u.c.k" / "f u c k" -> "fuck"
        $s = preg_replace_callback('/(?<![\p{L}\p{M}])(?:\p{L}[\s.\-_*+,]{1,3}){2,}\p{L}(?![\p{L}\p{M}])/u',
            fn($m) => preg_replace('/[\s.\-_*+,]+/u', '', $m[0]), $s) ?? $s;
        // "fuuuck" -> "fuck" (Latin letters only; Tamil vowel signs are left untouched)
        $s = preg_replace('/([a-z])\1+/u', '$1', $s) ?? $s;
        return $s;
    }

    private static function regex(): ?string
    {
        if (self::$regex !== null) return self::$regex ?: null;
        $words = require dirname(__DIR__) . '/config/badwords.php';
        $parts = [];
        foreach ((array) $words as $w) {
            if (!is_string($w) || ($w = trim($w)) === '') continue;
            $w = preg_replace('/([a-z])\1+/u', '$1', mb_strtolower($w, 'UTF-8'));   // same normalisation as the text
            $parts[] = str_replace('\ ', '\s+', preg_quote($w, '/'));
        }
        usort($parts, fn($a, $b) => strlen($b) - strlen($a));                     // longest first
        self::$regex = $parts ? '/(?<![\p{L}\p{M}])(' . implode('|', $parts) . ')(?![\p{L}\p{M}])/u' : '';
        return self::$regex ?: null;
    }
}

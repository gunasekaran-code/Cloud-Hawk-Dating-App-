<?php
/**
 * Abusive words that are NOT allowed in chat. Sending one blocks (suspends) the sender's account.
 * Matching is whole-word, case-insensitive, and ignores tricks like "f.u.c.k", "fuuuck", "sh1t", "@ss".
 * Add or remove words here — one per line. Keep them lower-case.
 * Avoid words with an innocent everyday meaning (e.g. "bc" = because, Tamil "paadu" = sing) — they would block innocent people.
 */
return [
    // ---- English ----
    'fuck', 'fucker', 'fucking', 'motherfucker', 'fck', 'fuk',
    'shit', 'bullshit', 'bitch', 'bitches', 'bastard', 'asshole', 'arsehole', 'dick', 'dickhead',
    'cunt', 'pussy', 'whore', 'slut', 'prick', 'twat', 'wanker', 'jerkoff', 'cocksucker',
    'nigger', 'nigga', 'faggot', 'fag', 'retard', 'rape', 'rapist', 'nudes', 'boobs', 'porn',

    // ---- Tamil (English letters) ----
    'otha', 'oththa', 'ommala', 'ommal', 'punda', 'pundai', 'pundamavane', 'thevidiya', 'thevudiya',
    'thevdiya', 'koothi', 'oombu', 'oombi', 'baadu', 'kena koothi', 'loosu punda',
    'soothu', 'naaye', 'paradesi',

    // ---- Tamil script ----
    'ஓத்தா', 'ஒத்தா', 'ஓம்மால', 'புண்ட', 'புண்டை', 'தேவிடியா', 'தேவுடியா', 'கூதி', 'சுன்னி', 'ஊம்பு', 'சூத்து',

    // ---- Hindi ----
    'madarchod', 'maderchod', 'bhenchod', 'behenchod', 'chutiya', 'chutiye', 'bhosdi', 'bhosdike',
    'gaand', 'gandu', 'randi', 'harami', 'lauda', 'lavda', 'lund',

    // ---- Telugu / Malayalam / Kannada (common) ----
    'dengu', 'lanjakoduku', 'lanja', 'puka', 'myre', 'poorr', 'thayoli', 'kunna', 'soole', 'boli maga',
];

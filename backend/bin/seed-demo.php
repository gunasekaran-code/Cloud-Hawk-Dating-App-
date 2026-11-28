<?php
declare(strict_types=1);

/**
 * Demo profiles for local testing. COMMAND LINE ONLY.
 *
 *   D:\xampp\php\php.exe backend\bin\seed-demo.php            create (or re-create) the demo profiles
 *   D:\xampp\php\php.exe backend\bin\seed-demo.php delete     remove all demo profiles + their photos
 *
 * Every demo account uses an @demo.amour.invalid address (cannot receive mail) and the
 * password "Demo@12345". Photos are generated illustrations, not pictures of real people.
 * A few demo members have already liked every real member, so liking them back makes a match.
 */

if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

$config = require __DIR__ . '/../config/config.php';
$c = $config['db'];
$pdo = new PDO(
    sprintf('mysql:host=%s;port=%d;dbname=%s;charset=%s', $c['host'], $c['port'], $c['name'], $c['charset']),
    $c['user'], $c['pass'],
    [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_EMULATE_PREPARES => false]
);
$uploads = $config['uploads']['dir'];
if (!is_dir($uploads)) mkdir($uploads, 0750, true);

const DOMAIN = '@demo.amour.invalid';
const PASSWORD = 'Demo@12345';

// ---------- remove old demo data ----------
$old = $pdo->query("SELECT ph.file_name FROM photos ph JOIN users u ON u.id = ph.user_id WHERE u.email LIKE '%" . DOMAIN . "'")->fetchAll(PDO::FETCH_COLUMN);
foreach ($old as $f) @unlink($uploads . '/' . basename($f));
$gone = $pdo->exec("DELETE FROM users WHERE email LIKE '%" . DOMAIN . "'");   // profiles, photos, swipes, matches cascade
echo "Removed $gone old demo profile(s).\n";
if (($argv[1] ?? '') === 'delete') exit(0);

// ---------- demo members ----------
// [name, identity, gender, interested_in, age, city, height, education, goal, occupation, languages, drinking, smoking, verified, likes_you, interests, bio]
$people = [
    ['Priya',    'Woman', 'female', 'male',     24, 'Thoothukudi', 162, "Bachelor's degree", 'long_term',  'Software engineer', 'Tamil, English', 'never', 'never', 1, 1,
        ['Coffee', 'Travel', 'Photography', 'Music', 'Reading', 'Beaches'], 'Filter coffee in the morning, sunsets at the harbour in the evening. Looking for someone who loves long talks.'],
    ['Kavya',    'Woman', 'female', 'everyone', 23, 'Thoothukudi', 158, 'In college', 'not_sure',   'Design student', 'Tamil, English, Hindi', 'socially', 'never', 0, 0,
        ['Art', 'Design', 'Anime', 'Netflix', 'Baking', 'Cats'], 'Sketching people in cafés. Will draw you if you buy the brownies.'],
    ['Divya',    'Woman', 'female', 'male',     26, 'Tirunelveli', 165, "Master's degree", 'marriage',   'Teacher', 'Tamil, English', 'never', 'never', 1, 1,
        ['Cooking', 'Reading', 'Spirituality', 'Gardening', 'Tea', 'Volunteering'], 'Family first, halwa second. I teach maths and still enjoy it.'],
    ['Meera',    'Woman', 'female', 'everyone', 25, 'Thoothukudi', 160, "Bachelor's degree", 'long_term',  'Doctor (intern)', 'Tamil, English, Malayalam', 'never', 'never', 1, 0,
        ['Yoga', 'Running', 'Podcasts', 'Science', 'Travel', 'Dogs'], 'Night shifts, early yoga. If you can make me laugh after a 24-hour duty, you win.'],
    ['Sneha',    'Woman', 'female', 'male',     22, 'Tirunelveli', 155, 'In college', 'friendship', 'Engineering student', 'Tamil, English', 'never', 'never', 0, 1,
        ['Dancing', 'Singing', 'Movies', 'Karaoke', 'Festivals', 'Shopping'], 'Classical dancer, movie buff and the loudest one at karaoke night.'],
    ['Lakshmi',  'Woman', 'female', 'male',     28, 'Thoothukudi', 167, "Master's degree", 'marriage',   'Chartered accountant', 'Tamil, English', 'never', 'never', 1, 0,
        ['Finance', 'Reading', 'Cooking', 'Travel', 'Tea', 'Board games'], 'Good with numbers, better with biryani. Looking for something real.'],
    ['Nila',     'Woman', 'female', 'everyone', 24, 'Nagercoil',   161, "Bachelor's degree", 'long_term',  'Content writer', 'Tamil, English', 'socially', 'never', 0, 0,
        ['Writing', 'Poetry', 'Beaches', 'Coffee', 'Photography', 'Road trips'], 'I write for a living and journal for fun. Kanyakumari sunrise is my happy place.'],
    ['Aishwarya','Woman', 'female', 'male',     27, 'Madurai',     164, "Master's degree", 'long_term',  'Architect', 'Tamil, English, Telugu', 'socially', 'never', 1, 0,
        ['Design', 'History', 'Travel', 'Photography', 'Art', 'Wine'], 'I notice buildings before people. Temple architecture walks, anyone?'],
    ['Harini',   'Woman', 'female', 'everyone', 21, 'Thoothukudi', 157, 'In college', 'not_sure',   'B.Com student', 'Tamil, English', 'never', 'never', 0, 0,
        ['Gaming', 'Anime', 'Music', 'Street food', 'Netflix', 'Pets'], 'Valorant by night, parotta by day. Be nice to my dog.'],
    ['Sara',     'Non-binary', 'other', 'everyone', 25, 'Tirunelveli', 166, "Bachelor's degree", 'friendship', 'Photographer', 'Tamil, English', 'socially', 'never', 1, 0,
        ['Photography', 'Concerts', 'Hiking', 'Camping', 'Music', 'Art'], 'Always carrying a camera. Let’s find the best view in the Western Ghats.'],
    ['Arjun',    'Man',   'male',   'everyone', 26, 'Thoothukudi', 178, "Bachelor's degree", 'long_term',  'Marine engineer', 'Tamil, English', 'socially', 'never', 1, 1,
        ['Football', 'Gym', 'Travel', 'Beaches', 'Movies', 'Road trips'], 'Six months at sea, six months exploring home. Bring snacks for the road trip.'],
    ['Karthik',  'Man',   'male',   'everyone', 24, 'Tirunelveli', 175, "Master's degree", 'not_sure',   'Data analyst', 'Tamil, English', 'never', 'never', 0, 0,
        ['Tech', 'Cricket', 'Podcasts', 'Coffee', 'Startups', 'Board games'], 'Spreadsheets at work, cricket at the weekend. Ask me for a podcast recommendation.'],
    ['Vikram',   'Man',   'male',   'female',   29, 'Thoothukudi', 181, "Bachelor's degree", 'marriage',   'Business owner', 'Tamil, English, Hindi', 'never', 'never', 1, 0,
        ['Startups', 'Cycling', 'Cooking', 'Travel', 'Finance', 'Dogs'], 'Running a small salt-export business. Early riser, weekend chef.'],
    ['Rahul',    'Man',   'male',   'everyone', 23, 'Nagercoil',   172, 'In grad school', 'friendship', 'MBA student', 'Tamil, English, Malayalam', 'socially', 'never', 0, 0,
        ['Guitar', 'Music', 'Concerts', 'Hiking', 'Badminton', 'Tea'], 'Learning guitar for three years and still only know four songs. They are good songs.'],
    ['Deepa',    'Woman', 'female', 'male',     30, 'Chennai',     163, 'Doctorate', 'long_term',  'Research scientist', 'Tamil, English', 'never', 'never', 1, 0,
        ['Science', 'Reading', 'Meditation', 'Travel', 'Languages', 'Self-care'], 'PhD in biotech. Moving back down south soon and would love to meet someone kind.'],
    ['Anu',      'Woman', 'female', 'everyone', 22, 'Thoothukudi', 159, 'In college', 'short_term', 'Fashion student', 'Tamil, English', 'socially', 'never', 0, 1,
        ['Fashion', 'Shopping', 'Brunch', 'Dancing', 'Photography', 'Festivals'], 'Thrift-store treasure hunter. Will judge your shoes, nicely.'],
];

$cities = [
    'Thoothukudi' => [8.76, 78.13], 'Tirunelveli' => [8.71, 77.76], 'Nagercoil' => [8.18, 77.41],
    'Madurai' => [9.93, 78.12], 'Chennai' => null,   // null = no location shared (still shown, after nearby people)
];
$palettes = [
    ['#7a2638', '#f0b7c1'], ['#4f1823', '#e7a6b3'], ['#8c3b5a', '#f6d0da'], ['#6b2f4a', '#d9a7c7'],
    ['#9b4153', '#ffd6cf'], ['#5a2340', '#c9a0dc'], ['#a0525e', '#ffe1d6'], ['#3f2a4f', '#b9a4e0'],
];

$font = 'C:/Windows/Fonts/arialbd.ttf';
if (!is_file($font)) $font = null;

$insUser = $pdo->prepare("INSERT INTO users (email, full_name, password_hash, email_verified_at, is_verified, last_active_at, last_login_at)
                          VALUES (?, ?, ?, NOW(), ?, NOW() - INTERVAL ? MINUTE, NOW() - INTERVAL ? MINUTE)");
$insProfile = $pdo->prepare("INSERT INTO profiles (user_id, display_name, birth_date, gender, gender_identity, show_gender, interested_in,
        min_age, max_age, city, bio, interests, occupation, relationship_goal, height_cm, height_unit, education, languages,
        drinking, smoking, lat, lng, max_distance_km, onboarding_step, onboarded_at)
    VALUES (?, ?, ?, ?, ?, 1, ?, 18, 45, ?, ?, ?, ?, ?, ?, 'cm', ?, ?, ?, ?, ?, ?, 300, 10, NOW())");
$insPhoto = $pdo->prepare('INSERT INTO photos (user_id, file_name, is_primary, position) VALUES (?, ?, ?, ?)');

$hash = password_hash(PASSWORD, PASSWORD_DEFAULT);
$likers = [];
foreach ($people as $i => [$name, $identity, $gender, $into, $age, $city, $height, $edu, $goal, $job, $langs, $drink, $smoke, $verified, $likesYou, $interests, $bio]) {
    $email = strtolower($name) . DOMAIN;
    $mins = [2, 8, 30, 90, 240, 600, 1440][$i % 7];        // some look online right now, others earlier
    $insUser->execute([$email, $name, $hash, $verified, $mins, $mins]);
    $uid = (int) $pdo->lastInsertId();

    $birth = (new DateTimeImmutable('today'))->modify("-$age years")->modify('-' . (30 + $i * 17) . ' days')->format('Y-m-d');
    $loc = $cities[$city];
    $lat = $loc ? round($loc[0] + (($i % 5) - 2) * 0.01, 2) : null;  // small spread inside the city
    $lng = $loc ? round($loc[1] + (($i % 3) - 1) * 0.01, 2) : null;
    $insProfile->execute([$uid, $name, $birth, $gender, $identity, $into, $city, $bio, implode(', ', $interests), $job, $goal,
        $height, $edu, $langs, $drink, $smoke, $lat, $lng]);

    $pal = $palettes[$i % count($palettes)];
    $alt = $palettes[($i + 3) % count($palettes)];
    $files = [
        avatar($uploads, $font, $pal, mb_substr($name, 0, 1), $name),
        poster($uploads, $font, $alt, $interests[0], $interests[1]),
        poster($uploads, $font, $pal, $interests[2], $city),
    ];
    foreach ($files as $pos => $f) $insPhoto->execute([$uid, $f, $pos === 0 ? 1 : 0, $pos]);

    if ($likesYou) $likers[] = $uid;
    echo sprintf("  + %-10s %-10s %2d  %-12s %s\n", $name, $identity, $age, $city, $likesYou ? '(already likes you)' : '');
}

// The "likes you" demo members like every real, onboarded member -> liking them back = instant match.
$real = $pdo->query("SELECT u.id FROM users u JOIN profiles p ON p.user_id = u.id
                     WHERE u.role = 'user' AND p.onboarded_at IS NOT NULL AND u.email NOT LIKE '%" . DOMAIN . "'")->fetchAll(PDO::FETCH_COLUMN);
$like = $pdo->prepare("INSERT IGNORE INTO swipes (swiper_id, target_id, action) VALUES (?, ?, 'like')");
foreach ($likers as $l) foreach ($real as $r) $like->execute([$l, (int) $r]);

echo "\nCreated " . count($people) . " demo profiles. Log in as any of them with <name>" . DOMAIN . " / " . PASSWORD . "\n";

// ---------- generated pictures ----------

function hex(GdImage $im, string $hex, int $alpha = 0): int
{
    [$r, $g, $b] = sscanf($hex, '#%02x%02x%02x');
    return imagecolorallocatealpha($im, $r, $g, $b, $alpha);
}

function gradient(array $pal, int $w = 800, int $h = 1000): GdImage
{
    $im = imagecreatetruecolor($w, $h);
    [$r1, $g1, $b1] = sscanf($pal[0], '#%02x%02x%02x');
    [$r2, $g2, $b2] = sscanf($pal[1], '#%02x%02x%02x');
    for ($y = 0; $y < $h; $y++) {
        $t = $y / ($h - 1);
        imageline($im, 0, $y, $w, $y, imagecolorallocate($im,
            (int) ($r2 + ($r1 - $r2) * $t), (int) ($g2 + ($g1 - $g2) * $t), (int) ($b2 + ($b1 - $b2) * $t)));
    }
    imagealphablending($im, true);
    // soft decorative circles
    $soft = imagecolorallocatealpha($im, 255, 255, 255, 112);
    imagefilledellipse($im, (int) ($w * 0.85), (int) ($h * 0.12), 420, 420, $soft);
    imagefilledellipse($im, (int) ($w * 0.1), (int) ($h * 0.7), 300, 300, $soft);
    return $im;
}

function centered(GdImage $im, ?string $font, float $size, int $y, int $color, string $text): void
{
    if (!$font) {
        imagestring($im, 5, (int) ((imagesx($im) - strlen($text) * 9) / 2), $y, $text, $color);
        return;
    }
    $box = imagettfbbox($size, 0, $font, $text);
    $x = (int) ((imagesx($im) - ($box[2] - $box[0])) / 2) - $box[0];
    imagettftext($im, $size, 0, $x, $y, $color, $font, $text);
}

function save(GdImage $im, string $dir): string
{
    $name = bin2hex(random_bytes(16)) . '.jpg';
    imagejpeg($im, $dir . '/' . $name, 88);
    return $name;
}

/** Main photo: a soft silhouette with the initial, name along the bottom. */
function avatar(string $dir, ?string $font, array $pal, string $initial, string $name): string
{
    $im = gradient($pal);
    $glass = imagecolorallocatealpha($im, 255, 255, 255, 70);
    imagefilledellipse($im, 400, 980, 640, 560, $glass);      // shoulders
    imagefilledellipse($im, 400, 520, 300, 330, $glass);      // head
    centered($im, $font, 120, 575, hex($im, '#ffffff', 20), mb_strtoupper($initial));
    centered($im, $font, 30, 930, hex($im, $pal[0]), mb_strtoupper($name));
    $f = save($im, $dir);
    imagedestroy($im);
    return $f;
}

/** Extra photos: a simple "interest card". */
function poster(string $dir, ?string $font, array $pal, string $big, string $small): string
{
    $im = gradient([$pal[1], $pal[0]]);
    $white = hex($im, '#ffffff');
    imagefilledrectangle($im, 340, 380, 460, 386, hex($im, '#ffffff', 60));
    centered($im, $font, 64, 520, $white, $big);
    centered($im, $font, 28, 600, hex($im, '#ffffff', 30), $small);
    $f = save($im, $dir);
    imagedestroy($im);
    return $f;
}

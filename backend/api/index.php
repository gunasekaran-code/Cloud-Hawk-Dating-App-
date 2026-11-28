<?php
declare(strict_types=1);

require __DIR__ . '/../src/bootstrap.php';

use App\{Csrf, Http, HttpException};
use App\Controllers\{AccountController, AdminController, AuthController, LocationController, OnboardingController, VerificationController, DiscoverController, MatchController, PhotoController, ProfileController, SafetyController, SavedController, StoreController, VoiceController};

$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

// Path after ".../api" e.g. "/auth/login" (works with PATH_INFO or mod_rewrite)
$path = $_SERVER['PATH_INFO'] ?? '';
if ($path === '') {
    $uri = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/';
    $pos = strpos($uri, '/api/');
    $path = $pos === false ? '/' : substr($uri, $pos + 4);
}
$path = '/' . trim($path, '/');

// CSRF protection for every state-changing request
Csrf::verify();

$routes = [
    ['GET',    '#^/auth/me$#',                   [AuthController::class, 'me']],
    ['POST',   '#^/auth/register$#',             [AuthController::class, 'register']],
    ['POST',   '#^/auth/login$#',                [AuthController::class, 'login']],
    ['POST',   '#^/auth/logout$#',               [AuthController::class, 'logout']],
    ['POST',   '#^/auth/password$#',             [AuthController::class, 'changePassword']],
    ['POST',   '#^/auth/delete$#',               [AuthController::class, 'deleteAccount']],
    ['POST',   '#^/auth/forgot$#',               [AuthController::class, 'forgotPassword']],
    ['POST',   '#^/auth/reset$#',                [AuthController::class, 'resetPassword']],
    ['POST',   '#^/auth/verify-email$#',         [AuthController::class, 'verifyEmail']],
    ['POST',   '#^/auth/resend-verification$#',  [AuthController::class, 'resendVerification']],
    ['POST',   '#^/auth/verify-code$#',          [AuthController::class, 'verifyCode']],

    ['PUT',    '#^/onboarding$#',                [OnboardingController::class, 'save']],
    ['POST',   '#^/onboarding/complete$#',       [OnboardingController::class, 'complete']],

    ['POST',   '#^/account/pause$#',             [AccountController::class, 'pause']],
    ['GET',    '#^/account/export$#',            [AccountController::class, 'export']],
    ['POST',   '#^/account/notifications$#',     [AccountController::class, 'notifications']],
    ['PUT',    '#^/account/settings$#',          [AccountController::class, 'settings']],
    ['PUT',    '#^/account/personal$#',          [AccountController::class, 'personal']],
    ['PUT',    '#^/account/preferences$#',       [AccountController::class, 'preferences']],

    ['PUT',    '#^/profile$#',                   [ProfileController::class, 'update']],
    ['GET',    '#^/users/(\d+)$#',               [ProfileController::class, 'show']],
    ['GET',    '#^/users/(\d+)/voice$#',         [VoiceController::class, 'serve']],
    ['POST',   '#^/profile/voice$#',             [VoiceController::class, 'upload']],
    ['DELETE', '#^/profile/voice$#',             [VoiceController::class, 'delete']],

    ['POST',   '#^/photos$#',                    [PhotoController::class, 'upload']],
    ['POST',   '#^/photos/order$#',              [PhotoController::class, 'reorder']],
    ['GET',    '#^/photos/(\d+)$#',              [PhotoController::class, 'serve']],
    ['DELETE', '#^/photos/(\d+)$#',              [PhotoController::class, 'delete']],
    ['POST',   '#^/photos/(\d+)/primary$#',      [PhotoController::class, 'makePrimary']],

    ['GET',    '#^/discover$#',                  [DiscoverController::class, 'list']],
    ['POST',   '#^/swipe$#',                     [DiscoverController::class, 'swipe']],
    ['POST',   '#^/swipe/reset-passes$#',     [DiscoverController::class, 'resetPasses']],
    ['POST',   '#^/swipe/undo$#',                [DiscoverController::class, 'undo']],
    ['GET',    '#^/likes$#',                     [DiscoverController::class, 'likes']],
    ['GET',    '#^/notifications$#',             [DiscoverController::class, 'notifications']],

    ['GET',    '#^/store$#',                     [StoreController::class, 'show']],
    ['POST',   '#^/store/purchase$#',            [StoreController::class, 'purchase']],
    ['POST',   '#^/boost$#',                     [StoreController::class, 'boost']],

    ['GET',    '#^/saved$#',                     [SavedController::class, 'list']],
    ['POST',   '#^/saved/(\d+)$#',              [SavedController::class, 'save']],
    ['DELETE', '#^/saved/(\d+)$#',              [SavedController::class, 'remove']],

    ['GET',    '#^/matches$#',                   [MatchController::class, 'list']],
    ['DELETE', '#^/matches/(\d+)$#',             [MatchController::class, 'unmatch']],
    ['GET',    '#^/matches/(\d+)/messages$#',    [MatchController::class, 'messages']],
    ['POST',   '#^/matches/(\d+)/messages$#',    [MatchController::class, 'send']],
    ['POST',   '#^/matches/(\d+)/media$#',     [MatchController::class, 'sendMedia']],
    ['GET',    '#^/matches/(\d+)/media/(\d+)$#', [MatchController::class, 'media']],
    ['POST',   '#^/matches/(\d+)/typing$#',      [MatchController::class, 'typing']],

    ['GET',    '#^/location$#',                  [LocationController::class, 'get']],
    ['GET',    '#^/location/nearby$#',           [LocationController::class, 'nearby']],
    ['POST',   '#^/location$#',                  [LocationController::class, 'update']],
    ['DELETE', '#^/location$#',                  [LocationController::class, 'clear']],

    ['GET',    '#^/verification$#',              [VerificationController::class, 'status']],
    ['POST',   '#^/verification$#',              [VerificationController::class, 'submit']],
    ['GET',    '#^/verification/selfie/(\d+)$#', [VerificationController::class, 'selfie']],

    ['GET',    '#^/blocks$#',                    [SafetyController::class, 'blocked']],
    ['POST',   '#^/blocks$#',                    [SafetyController::class, 'block']],
    ['DELETE', '#^/blocks/(\d+)$#',              [SafetyController::class, 'unblock']],
    ['POST',   '#^/reports$#',                   [SafetyController::class, 'report']],

    // ---- Admin panel ----
    ['POST',   '#^/admin/login$#',               [AdminController::class, 'login']],
    ['POST',   '#^/admin/logout$#',              [AdminController::class, 'logout']],
    ['GET',    '#^/admin/me$#',                  [AdminController::class, 'me']],
    ['GET',    '#^/admin/stats$#',               [AdminController::class, 'stats']],
    ['GET',    '#^/admin/settings$#',            [AdminController::class, 'settings']],
    ['POST',   '#^/admin/settings$#',            [AdminController::class, 'updateSettings']],
    ['GET',    '#^/admin/users$#',               [AdminController::class, 'users']],
    ['GET',    '#^/admin/users/(\d+)$#',         [AdminController::class, 'user']],
    ['POST',   '#^/admin/users/(\d+)/status$#',  [AdminController::class, 'setStatus']],
    ['POST',   '#^/admin/users/(\d+)/verify$#',  [AdminController::class, 'setVerified']],
    ['GET',    '#^/admin/verifications$#',       [VerificationController::class, 'adminList']],
    ['POST',   '#^/admin/verifications/(\d+)$#', [VerificationController::class, 'adminReview']],
    ['GET',    '#^/admin/flags$#',               [AdminController::class, 'flags']],
    ['POST',   '#^/admin/flags/(\d+)$#',         [AdminController::class, 'reviewFlag']],
    ['DELETE', '#^/admin/users/(\d+)$#',         [AdminController::class, 'deleteUser']],
    ['DELETE', '#^/admin/photos/(\d+)$#',        [AdminController::class, 'deletePhoto']],
    ['GET',    '#^/admin/reports$#',             [AdminController::class, 'reports']],
    ['POST',   '#^/admin/reports/(\d+)$#',       [AdminController::class, 'updateReport']],
];

$pathMatched = false;
foreach ($routes as [$verb, $regex, $handler]) {
    if (!preg_match($regex, $path, $m)) continue;
    $pathMatched = true;
    if ($verb !== $method) continue;
    $args = array_map('intval', array_slice($m, 1));
    $handler(...$args);
    exit;
}

throw $pathMatched ? new HttpException(405, 'Method not allowed') : new HttpException(404, 'Endpoint not found');

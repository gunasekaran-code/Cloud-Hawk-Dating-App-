<?php
declare(strict_types=1);

namespace App\Controllers;

use App\{Auth, Http, HttpException, ImageUpload, RateLimiter};
use App\Models\{Block, Photo};

/**
 * Photos are stored in backend/storage/uploads (denied by .htaccess) and are
 * only served through this controller to logged-in users.
 *
 * Upload safety:
 *  - size limit, real MIME check with finfo (not the browser-sent type)
 *  - image is decoded and RE-ENCODED with GD -> strips EXIF/GPS data and
 *    any embedded scripts/polyglot payloads
 *  - random file name, fixed .jpg extension (user's filename never used)
 */
final class PhotoController
{
    private const MAX_DIM = 1600;

    /** A member's photos as the API returns them. */
    public static function listFor(int $uid): array
    {
        return array_map(fn($r) => [
            'id'         => (int) $r['id'],
            'is_primary' => (bool) $r['is_primary'],
            'position'   => (int) $r['position'],
            'url'        => 'api/photos/' . (int) $r['id'],
        ], Photo::forUser($uid));
    }

    /** Drag & drop reorder: body {ids: [photoId, ...]} with ALL of the member's photo ids. */
    public static function reorder(): void
    {
        $uid = Auth::require();
        $ids = Http::body()['ids'] ?? null;
        $current = Photo::order($uid);
        if (!is_array($ids) || count($ids) !== count($current)) {
            throw new HttpException(422, 'Invalid photo order');
        }
        $ids = array_map('intval', $ids);
        $sorted = $ids; sort($sorted);
        $have = $current; sort($have);
        if ($sorted !== $have) {
            throw new HttpException(422, 'Invalid photo order');
        }
        Photo::applyOrder($uid, $ids);
        Http::json(['photos' => self::listFor($uid)]);
    }

    public static function primaryUrl(int $uid): ?string
    {
        $id = Photo::primaryId($uid);
        return $id !== null ? 'api/photos/' . $id : null;
    }

    public static function upload(): void
    {
        $uid = Auth::require();
        RateLimiter::hit('upload', (string) $uid);

        $max = APP_CONFIG['uploads']['max_photos'];
        $count = Photo::count($uid);
        if ($count >= $max) {
            throw new HttpException(422, "You can upload at most $max photos");
        }

        $name = ImageUpload::fromRequest('photo', self::MAX_DIM);
        Photo::add($uid, $name, $count);
        Http::json(['photos' => self::listFor($uid)], 201);
    }

    /**
     * Serve a photo. Admins (for moderation) or logged-in members who are not
     * blocked by/blocking the owner.
     */
    public static function serve(int $photoId): void
    {
        $p = Photo::find($photoId);
        if (Auth::adminId() !== null) {
            Auth::requireAdmin();
            if (!$p) throw new HttpException(404, 'Not found');
        } else {
            $uid = Auth::require();
            if (!$p || ((int) $p['user_id'] !== $uid && Block::eitherWay($uid, (int) $p['user_id']))) {
                throw new HttpException(404, 'Not found');
            }
        }
        ImageUpload::output($p['file_name']);
    }

    public static function delete(int $photoId): void
    {
        $uid = Auth::require();
        $p = Photo::findOwned($photoId, $uid);
        if (!$p) throw new HttpException(404, 'Photo not found');

        Photo::deleteOwned($photoId, $uid);
        self::deleteFile($p['file_name']);
        Photo::applyOrder($uid, Photo::order($uid));   // close the gap, keep a primary
        Http::json(['photos' => self::listFor($uid)]);
    }

    public static function makePrimary(int $photoId): void
    {
        $uid = Auth::require();
        if (!Photo::findOwned($photoId, $uid)) {
            throw new HttpException(404, 'Photo not found');
        }
        $order = array_values(array_filter(Photo::order($uid), fn($id) => $id !== $photoId));
        Photo::applyOrder($uid, [$photoId, ...$order]);
        Http::json(['photos' => self::listFor($uid)]);
    }

    public static function deleteFile(string $name): void
    {
        ImageUpload::delete($name);
    }

    /** Remove every photo file of a member (before the account is deleted). */
    public static function deleteFilesOf(int $uid): void
    {
        foreach (Photo::fileNames($uid) as $name) {
            self::deleteFile($name);
        }
    }
}

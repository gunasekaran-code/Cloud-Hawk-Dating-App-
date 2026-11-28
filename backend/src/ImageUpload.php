<?php
declare(strict_types=1);

namespace App;

/**
 * Safe image upload pipeline, shared by profile photos and verification selfies.
 *  - size limit, real MIME check with finfo (not the browser-sent type)
 *  - decoded and RE-ENCODED with GD -> strips EXIF/GPS and any embedded payloads
 *  - phone photos are rotated upright first (EXIF orientation)
 *  - random file name, fixed .jpg extension, stored outside the web root
 */
final class ImageUpload
{
    private const ALLOWED = ['image/jpeg', 'image/png', 'image/webp'];

    /** Validates $_FILES[$field], saves it, and returns the new file name. */
    public static function fromRequest(string $field, int $maxDim = 1600): string
    {
        $f = $_FILES[$field] ?? null;
        if (!$f || !is_array($f) || !is_string($f['tmp_name'] ?? null) || ($f['error'] ?? 1) !== UPLOAD_ERR_OK) {
            throw new HttpException(422, 'Upload failed. Choose an image up to 5 MB.');
        }
        if (!is_uploaded_file($f['tmp_name']) || $f['size'] > APP_CONFIG['uploads']['max_bytes']) {
            throw new HttpException(422, 'Image must be smaller than 5 MB');
        }
        $tmp = $f['tmp_name'];

        $mime = (new \finfo(FILEINFO_MIME_TYPE))->file($tmp);
        if (!in_array($mime, self::ALLOWED, true)) {
            throw new HttpException(422, 'Only JPG, PNG or WEBP images are allowed');
        }
        $info = @getimagesize($tmp);
        if (!$info || $info[0] < 100 || $info[1] < 100 || $info[0] * $info[1] > 40_000_000) {
            throw new HttpException(422, 'Image dimensions are not valid');
        }

        $src = match ($mime) {
            'image/jpeg' => @imagecreatefromjpeg($tmp),
            'image/png'  => @imagecreatefrompng($tmp),
            'image/webp' => @imagecreatefromwebp($tmp),
        };
        if (!$src) {
            throw new HttpException(422, 'Could not read this image');
        }

        // Rotate phone photos upright before the EXIF data is thrown away
        if ($mime === 'image/jpeg' && function_exists('exif_read_data')) {
            $exif = @exif_read_data($tmp);
            $angle = match ((int) ($exif['Orientation'] ?? 1)) { 3 => 180, 6 => -90, 8 => 90, default => 0 };
            if ($angle !== 0 && ($rotated = imagerotate($src, $angle, 0))) {
                $src = $rotated;
            }
        }

        [$w, $h] = [imagesx($src), imagesy($src)];
        $scale = min(1, $maxDim / max($w, $h));
        $nw = (int) round($w * $scale);
        $nh = (int) round($h * $scale);
        $dst = imagecreatetruecolor($nw, $nh);
        imagefill($dst, 0, 0, imagecolorallocate($dst, 255, 255, 255));
        imagecopyresampled($dst, $src, 0, 0, 0, 0, $nw, $nh, $w, $h);

        $name = bin2hex(random_bytes(16)) . '.jpg';
        if (!imagejpeg($dst, self::dir() . '/' . $name, 85)) {
            throw new HttpException(500, 'Could not save image');
        }
        return $name;
    }

    public static function path(string $name): string
    {
        return self::dir() . '/' . basename($name);
    }

    public static function delete(string $name): void
    {
        $p = self::path($name);
        if (is_file($p)) @unlink($p);
    }

    /** Stream a stored image to the browser (private caching only). */
    public static function output(string $name): never
    {
        $p = self::path($name);
        if (!is_file($p)) throw new HttpException(404, 'Not found');
        header('Content-Type: image/jpeg');
        header('Content-Length: ' . filesize($p));
        header('Cache-Control: private, max-age=3600');
        readfile($p);
        exit;
    }

    private static function dir(): string
    {
        $d = APP_CONFIG['uploads']['dir'];
        if (!is_dir($d)) mkdir($d, 0750, true);
        return realpath($d);
    }
}

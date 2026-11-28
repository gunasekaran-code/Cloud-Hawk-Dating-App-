<?php
declare(strict_types=1);

namespace App\Controllers;

use App\{Auth, Http, HttpException, RateLimiter};
use App\Models\{Block, Profile};

/**
 * Voice intro: a short clip the member records in the app (not an uploaded song).
 * Stored outside the web root in storage/uploads/voice and only streamed to logged-in members.
 */
final class VoiceController
{
    private const MAX_BYTES   = 2 * 1024 * 1024;   // 30 s of opus is ~250 KB; this leaves room for other codecs
    private const MAX_SECONDS = 30;
    /** What browsers' MediaRecorder produces (finfo sometimes reports audio-only webm as video/webm). */
    private const TYPES = [
        'audio/webm' => 'webm', 'video/webm' => 'webm', 'audio/ogg' => 'ogg', 'application/ogg' => 'ogg',
        'audio/mp4' => 'm4a', 'video/mp4' => 'm4a', 'audio/x-m4a' => 'm4a', 'audio/aac' => 'aac',
        'audio/mpeg' => 'mp3', 'audio/wav' => 'wav', 'audio/x-wav' => 'wav',
    ];

    private static function dir(): string
    {
        $dir = APP_CONFIG['uploads']['dir'] . '/voice';
        if (!is_dir($dir)) mkdir($dir, 0750, true);
        return $dir;
    }

    /** POST /profile/voice — multipart: file (the recording), seconds (its length). */
    public static function upload(): void
    {
        $uid = Auth::require();
        RateLimiter::hit('upload', (string) $uid);

        $seconds = (int) ($_POST['seconds'] ?? 0);
        if ($seconds < 1) throw new HttpException(422, 'The recording is too short. Hold on for at least a second.');
        if ($seconds > self::MAX_SECONDS) throw new HttpException(422, 'Voice intros can be up to ' . self::MAX_SECONDS . ' seconds');

        $f = $_FILES['file'] ?? null;
        if (!$f || !is_array($f) || ($f['error'] ?? 1) !== UPLOAD_ERR_OK || !is_uploaded_file((string) $f['tmp_name'])) {
            throw new HttpException(422, 'Upload failed, please record again');
        }
        if ($f['size'] > self::MAX_BYTES) throw new HttpException(422, 'The recording is too large');
        $mime = (new \finfo(FILEINFO_MIME_TYPE))->file($f['tmp_name']) ?: '';
        if (!isset(self::TYPES[$mime])) throw new HttpException(422, 'That is not a voice recording');

        $name = bin2hex(random_bytes(16)) . '.' . self::TYPES[$mime];
        if (!move_uploaded_file($f['tmp_name'], self::dir() . '/' . $name)) {
            throw new HttpException(500, 'Could not save the recording');
        }
        $old = Profile::voice($uid);
        // Browsers play audio/webm even when finfo said video/webm
        Profile::setVoice($uid, $name, str_replace('video/', 'audio/', $mime === 'application/ogg' ? 'audio/ogg' : $mime), $seconds);
        if ($old) self::deleteFile($old['file']);
        Http::json(['user' => ProfileController::loadOwn($uid)]);
    }

    /** DELETE /profile/voice */
    public static function delete(): void
    {
        $uid = Auth::require();
        $old = Profile::voice($uid);
        Profile::setVoice($uid, null, null, null);
        if ($old) self::deleteFile($old['file']);
        Http::json(['user' => ProfileController::loadOwn($uid)]);
    }

    /** GET /users/{id}/voice — any logged-in member, except when blocked either way. Supports seeking (Range). */
    public static function serve(int $userId): void
    {
        $uid = Auth::require();
        if ($userId !== $uid && Block::eitherWay($uid, $userId)) throw new HttpException(404, 'Not found');
        $v = Profile::voice($userId);
        $path = $v ? self::dir() . '/' . basename($v['file']) : '';
        if (!$v || !is_file($path)) throw new HttpException(404, 'Not found');
        session_write_close();

        $size = filesize($path);
        [$start, $end] = [0, $size - 1];
        if (preg_match('/bytes=(\d*)-(\d*)/', $_SERVER['HTTP_RANGE'] ?? '', $r)) {
            if ($r[1] !== '') $start = (int) $r[1];
            if ($r[2] !== '') $end = min((int) $r[2], $size - 1);
            if ($r[1] === '' && $r[2] !== '') { $start = max(0, $size - (int) $r[2]); $end = $size - 1; }
            if ($start > $end || $start >= $size) { header("Content-Range: bytes */$size"); http_response_code(416); exit; }
            http_response_code(206);
            header("Content-Range: bytes $start-$end/$size");
        }
        header('Content-Type: ' . $v['mime']);
        header('Content-Length: ' . ($end - $start + 1));
        header('Accept-Ranges: bytes');
        header('Cache-Control: private, max-age=86400');
        header('X-Content-Type-Options: nosniff');
        header('Content-Disposition: inline');
        $fp = fopen($path, 'rb');
        fseek($fp, $start);
        echo fread($fp, $end - $start + 1);
        fclose($fp);
        exit;
    }

    /** Remove a member's voice file (before the account is deleted). */
    public static function deleteFileOf(int $uid): void
    {
        if ($v = Profile::voice($uid)) self::deleteFile($v['file']);
    }

    private static function deleteFile(string $name): void
    {
        $path = self::dir() . '/' . basename($name);
        if (is_file($path)) @unlink($path);
    }
}

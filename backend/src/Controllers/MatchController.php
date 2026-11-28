<?php
declare(strict_types=1);

namespace App\Controllers;

use App\{Auth, Http, HttpException, ImageUpload, Mailer, MessageFilter, Profanity, RateLimiter, Validator};
use App\Models\{Block, Matches, Message, MessageFlag, Profile, Swipe, User};

final class MatchController
{
    /** Returns the match row only if the current user is part of it (prevents IDOR). */
    public static function requireMember(int $matchId, int $uid): array
    {
        $m = Matches::findForMember($matchId, $uid);
        if (!$m) throw new HttpException(404, 'Match not found');
        $m['other_id'] = (int) ($m['user_a_id'] == $uid ? $m['user_b_id'] : $m['user_a_id']);
        return $m;
    }

    public static function list(): void
    {
        $uid = Auth::require();
        $out = [];
        foreach (Matches::listFor($uid) as $r) {
            $name = Profile::displayName((int) $r['other_id']);
            if ($name === null) continue;
            $out[] = [
                'id'           => (int) $r['id'],
                'user_id'      => (int) $r['other_id'],
                'display_name' => $name,
                'photo'        => PhotoController::primaryUrl((int) $r['other_id']),
                'last_message' => $r['last_message'],
                'last_at'      => $r['last_at'] ?? $r['created_at'],
                'unread'       => (int) $r['unread'],
            ];
        }
        Http::json(['matches' => $out]);
    }

    public static function unmatch(int $matchId): void
    {
        $uid = Auth::require();
        $m = self::requireMember($matchId, $uid);
        Matches::deactivate($matchId);
        // Remove the like so they don't re-match instantly
        Swipe::turnIntoPass($uid, $m['other_id']);
        Http::json(['ok' => true]);
    }

    // ---------------- Messages ----------------

    /**
     * Messages with LONG-POLLING (real-time without WebSockets).
     * Query: after=<last message id>, seen=<last known read-receipt id>, typing=<0|1 known typing state>, wait=1
     * With wait=1 the request waits up to 20 s and returns as soon as something changes:
     * a new message, a new read receipt, or the other person starts/stops typing.
     */
    public static function messages(int $matchId): void
    {
        $uid = Auth::require();
        $m = self::requireMember($matchId, $uid);
        $int = fn(string $k) => isset($_GET[$k]) && ctype_digit((string) $_GET[$k]) ? (int) $_GET[$k] : 0;
        $after = $int('after');
        $knownSeen = $int('seen');
        $knownTyping = $int('typing') === 1;
        $wait = ($_GET['wait'] ?? '') === '1';

        // Release the session lock so the user's other requests aren't blocked while we wait
        session_write_close();
        if ($wait) set_time_limit(45);

        $deadline = microtime(true) + ($wait ? 20 : 0);
        do {
            $rows = Message::after($matchId, $after);
            $seen = Message::lastReadOfMine($matchId, $uid);
            $typing = Message::isTyping($matchId, $m['other_id']);
            if ($rows || $seen !== $knownSeen || $typing !== $knownTyping || microtime(true) >= $deadline) {
                break;
            }
            usleep(800_000);
        } while (true);

        Message::markReadFor($matchId, $uid);

        Http::json([
            'match'        => ['id' => (int) $m['id'], 'active' => (bool) $m['is_active'], 'other' => ProfileController::loadPublic($m['other_id'], $uid)],
            'last_seen_id' => $seen,
            'typing'       => $typing,
            'messages'     => array_map(fn($r) => self::shapeMessage($r, $uid), $rows),
        ]);
    }

    private static function shapeMessage(array $r, int $uid): array
    {
        return [
            'id'         => (int) $r['id'],
            'mine'       => (int) $r['sender_id'] === $uid,
            'body'       => $r['body'],          // plain text; Angular escapes on render
            'flag'       => $r['flag'],          // safety warning shown to the recipient
            'attachment' => $r['attachment_type'] ?? null
                ? ['type' => $r['attachment_type'], 'url' => 'api/matches/' . (int) ($r['match_id'] ?? 0) . '/media/' . (int) $r['id']]
                : null,
            'created_at' => $r['created_at'],
        ];
    }

    /** The match must be active, not blocked, and the other person's account must still be active. */
    private static function requireCanMessage(int $matchId, int $uid): array
    {
        $m = self::requireMember($matchId, $uid);
        if (!(int) $m['is_active'] || !User::isActiveMember($m['other_id'])
            || Block::eitherWay($uid, $m['other_id'])) {
            throw new HttpException(403, 'You can no longer message this person');
        }
        return $m;
    }

    /**
     * Abusive language: the message is NOT delivered and the sender's account is
     * blocked immediately. An admin sees it under Flagged messages and can re-activate.
     */
    private static function blockIfAbusive(string $text, int $uid, int $matchId): void
    {
        $word = Profanity::check($text);
        if ($word === null) return;
        User::suspend($uid, 'Abusive language in chat');
        MessageFlag::createAbuse($matchId, $uid, $word, $text);
        Message::stopAllTyping($uid);
        Auth::logout();
        throw new HttpException(403,
            'Your account has been blocked because your message contained abusive language. ' .
            'Amour has zero tolerance for abuse. If you think this is a mistake, contact support.',
            ['suspended' => '1']);
    }

    /** "I'm typing" ping (the client sends it at most every few seconds while typing). */
    public static function typing(int $matchId): void
    {
        $uid = Auth::require();
        $m = self::requireMember($matchId, $uid);
        if ((int) $m['is_active']) {
            Message::touchTyping($matchId, $uid);
        }
        Http::json(['ok' => true]);
    }

    public static function send(int $matchId): void
    {
        $uid = Auth::require();
        $m = self::requireCanMessage($matchId, $uid);
        RateLimiter::hit('message', (string) $uid);
        $body = Http::body();
        $in = (new Validator($body))->string('body', 1, 2000)->validate();
        $confirmed = ($body['confirm'] ?? false) === true;

        self::blockIfAbusive($in['body'], $uid, $matchId);

        // ---- Safety filter (money = scam warning; links = confirm early). Phone numbers are allowed. ----
        $hit = MessageFilter::check($in['body']);
        $flag = null;
        if ($hit) {
            $early = Message::countInMatch($matchId) < (int) APP_CONFIG['features']['safety_first_messages'];
            if ($hit['reason'] === 'money') {
                $flag = 'money';                                    // always flagged + sent to admin review
            } elseif ($early) {
                if (!$confirmed) {
                    throw new HttpException(409,
                        "Safety check: you're sharing a link very early. Scammers often use links for phishing. Send anyway?",
                        ['confirm' => $hit['reason']]);
                }
                $flag = $hit['reason'];
            }
        }

        $id = Message::create($matchId, $uid, $in['body'], $flag);
        Message::stopTyping($matchId, $uid);
        if ($flag === 'money' || $flag === 'link') {
            MessageFlag::create($id, $uid, $flag, $hit['matched']);
        }
        self::emailNewMessage((int) $m['other_id'], $uid, $matchId);
        Http::json(['message' => self::shapeMessage(Message::find($id), $uid)], 201);
    }

    // ---------------- Photos & videos in chat ----------------

    private const VIDEO_TYPES = ['video/mp4' => 'mp4', 'video/webm' => 'webm', 'video/quicktime' => 'mov'];
    private const VIDEO_MAX = 25 * 1024 * 1024;

    private static function mediaDir(): string
    {
        $dir = APP_CONFIG['uploads']['dir'] . '/chat';
        if (!is_dir($dir)) mkdir($dir, 0750, true);
        return $dir;
    }

    /** POST /matches/{id}/media — multipart: file (image or video), caption (optional). */
    public static function sendMedia(int $matchId): void
    {
        $uid = Auth::require();
        $m = self::requireCanMessage($matchId, $uid);
        RateLimiter::hit('upload', (string) $uid);

        $caption = trim(preg_replace('/[\x00-\x09\x0B-\x1F\x7F]/u', '', (string) ($_POST['caption'] ?? '')) ?? '');
        if (mb_strlen($caption) > 500) throw new HttpException(422, 'Caption is too long (max 500 characters)');
        if ($caption !== '') self::blockIfAbusive($caption, $uid, $matchId);

        $f = $_FILES['file'] ?? null;
        if (!$f || !is_array($f) || ($f['error'] ?? 1) !== UPLOAD_ERR_OK || !is_uploaded_file((string) $f['tmp_name'])) {
            $tooBig = in_array($f['error'] ?? 0, [UPLOAD_ERR_INI_SIZE, UPLOAD_ERR_FORM_SIZE], true);
            throw new HttpException(422, $tooBig ? 'File is too large (videos up to 25 MB, photos up to 5 MB)' : 'Upload failed, please try again');
        }
        $mime = (new \finfo(FILEINFO_MIME_TYPE))->file($f['tmp_name']) ?: '';

        if (str_starts_with($mime, 'image/')) {
            // Re-encoded with GD: strips EXIF/GPS and hidden payloads
            $name = 'chat/' . ImageUpload::fromRequest('file', 1600);
            rename(APP_CONFIG['uploads']['dir'] . '/' . substr($name, 5), self::mediaDir() . '/' . substr($name, 5));
            [$type, $outMime] = ['image', 'image/jpeg'];
        } elseif (isset(self::VIDEO_TYPES[$mime])) {
            if ($f['size'] > self::VIDEO_MAX) throw new HttpException(422, 'Videos can be up to 25 MB');
            $name = 'chat/' . bin2hex(random_bytes(16)) . '.' . self::VIDEO_TYPES[$mime];
            if (!move_uploaded_file($f['tmp_name'], self::mediaDir() . '/' . substr($name, 5))) {
                throw new HttpException(500, 'Could not save the video');
            }
            [$type, $outMime] = ['video', $mime];
        } else {
            throw new HttpException(422, 'Only photos (JPG, PNG, WEBP) and videos (MP4, WEBM, MOV) can be sent');
        }

        $id = Message::createMedia($matchId, $uid, $caption, $type, substr($name, 5), $outMime);
        Message::stopTyping($matchId, $uid);
        self::emailNewMessage((int) $m['other_id'], $uid, $matchId);
        Http::json(['message' => self::shapeMessage(Message::find($id), $uid)], 201);
    }

    /** GET /matches/{id}/media/{messageId} — only the two people in the match. Supports video seeking (Range). */
    public static function media(int $matchId, int $messageId): void
    {
        $uid = Auth::require();
        self::requireMember($matchId, $uid);
        $msg = Message::attachment($messageId, $matchId);
        $path = $msg ? self::mediaDir() . '/' . basename($msg['attachment_file']) : '';
        if (!$msg || !is_file($path)) throw new HttpException(404, 'Not found');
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
        header('Content-Type: ' . $msg['attachment_mime']);
        header('Content-Length: ' . ($end - $start + 1));
        header('Accept-Ranges: bytes');
        header('Cache-Control: private, max-age=86400');
        header('X-Content-Type-Options: nosniff');
        header('Content-Disposition: inline');
        $fp = fopen($path, 'rb');
        fseek($fp, $start);
        $left = $end - $start + 1;
        while ($left > 0 && !feof($fp)) {
            $chunk = fread($fp, min(65536, $left));
            echo $chunk;
            $left -= strlen($chunk);
            flush();
        }
        fclose($fp);
        exit;
    }

    /**
     * Called when an account is deleted. Its matches (and every message in them, from both
     * people) are removed by ON DELETE CASCADE, so remove all their photo/video files too.
     */
    public static function deleteMediaOf(int $uid): void
    {
        foreach (Message::attachmentFilesOf($uid) as $file) {
            @unlink(self::mediaDir() . '/' . basename($file));
        }
    }

    /**
     * "Messages" notification setting: email the recipient when they are offline.
     * At most one email per 30 minutes per person; message text is never put in the email.
     */
    private static function emailNewMessage(int $to, int $from, int $matchId): void
    {
        $u = User::messageMailInfo($to);
        if (!$u || !(int) $u['notify_messages'] || $u['email_verified_at'] === null || (int) $u['online'] || (int) $u['recently_emailed']) {
            return;
        }
        User::markMessageEmailed($to);
        $name = Profile::displayName($from) ?? 'Someone';
        try {
            Mailer::send($u['email'], "New message from $name 💬",
                "$name sent you a message on Amour.\n\nOpen the chat to reply.\n\n" .
                "You can turn these emails off in Settings → Notifications → Messages.",
                APP_CONFIG['app_url'] . '/chat/' . $matchId, 'Open chat');
        } catch (\Throwable $e) {
            error_log('Amour: message email failed: ' . $e->getMessage());
        }
    }
}

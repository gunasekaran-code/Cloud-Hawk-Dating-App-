<?php
declare(strict_types=1);

namespace App;

/**
 * Mailer with three drivers (config: mail.driver):
 *   log  - write emails to storage/logs/mail.log (development, default)
 *   smtp - send through an SMTP server (Gmail, Brevo, hosting SMTP...) over TLS
 *   mail - PHP mail() (needs sendmail configured in php.ini)
 *
 * Emails are multipart: plain text + branded HTML. All user-supplied values in
 * the HTML are escaped.
 */
final class Mailer
{
    public static function send(string $to, string $subject, string $text, ?string $buttonUrl = null, ?string $buttonLabel = null): void
    {
        if (!filter_var($to, FILTER_VALIDATE_EMAIL) || preg_match('/[\r\n]/', $to . $subject)) {
            throw new \InvalidArgumentException('Invalid email header');
        }
        $m = APP_CONFIG['mail'];

        if ($m['driver'] === 'log') {
            $entry = sprintf("==== %s ====\nTo: %s\nSubject: %s\n\n%s\n%s\n\n", date('Y-m-d H:i:s'), $to, $subject, $text,
                $buttonUrl ? "Link: $buttonUrl" : '');
            file_put_contents(dirname(__DIR__) . '/storage/logs/mail.log', $entry, FILE_APPEND | LOCK_EX);
            return;
        }

        $boundary = 'vh_' . bin2hex(random_bytes(12));
        $plain = $text . ($buttonUrl ? "\n\n$buttonLabel: $buttonUrl" : '');
        $body  = "--$boundary\r\nContent-Type: text/plain; charset=UTF-8\r\nContent-Transfer-Encoding: base64\r\n\r\n"
               . chunk_split(base64_encode($plain))
               . "--$boundary\r\nContent-Type: text/html; charset=UTF-8\r\nContent-Transfer-Encoding: base64\r\n\r\n"
               . chunk_split(base64_encode(self::html($subject, $text, $buttonUrl, $buttonLabel)))
               . "--$boundary--\r\n";

        $headers = [
            'From'         => self::encodeName($m['name']) . ' <' . $m['from'] . '>',
            'To'           => $to,
            'Subject'      => '=?UTF-8?B?' . base64_encode($subject) . '?=',
            'Date'         => date('r'),
            'Message-ID'   => '<' . bin2hex(random_bytes(16)) . '@' . (explode('@', $m['from'])[1] ?? 'localhost') . '>',
            'MIME-Version' => '1.0',
            'Content-Type' => "multipart/alternative; boundary=\"$boundary\"",
        ];

        try {
            if ($m['driver'] === 'smtp') {
                self::smtp($m['smtp'], $m['from'], $to, $headers, $body);
            } else {
                $extra = $headers;
                unset($extra['To'], $extra['Subject']);
                if (!@mail($to, $headers['Subject'], $body, $extra)) {
                    throw new \RuntimeException('mail() returned false');
                }
            }
        } catch (\Throwable $e) {
            // Never break the user's request because email failed; log it instead.
            error_log("Mail to $to failed: " . $e->getMessage());
        }
    }

    // ------------------------------------------------------------------ SMTP

    private static function smtp(array $c, string $from, string $to, array $headers, string $body): void
    {
        $secure = $c['encryption'] ?? 'tls';                 // 'tls' (STARTTLS, port 587) or 'ssl' (port 465)
        $remote = ($secure === 'ssl' ? 'ssl://' : 'tcp://') . $c['host'] . ':' . (int) $c['port'];
        $ctx = stream_context_create(['ssl' => ['verify_peer' => true, 'verify_peer_name' => true, 'peer_name' => $c['host']]]);
        $fp = @stream_socket_client($remote, $errno, $errstr, 15, STREAM_CLIENT_CONNECT, $ctx);
        if (!$fp) {
            throw new \RuntimeException("SMTP connect failed: $errstr ($errno)");
        }
        stream_set_timeout($fp, 15);

        try {
            self::expect($fp, 220);
            $host = gethostname() ?: 'localhost';
            self::cmd($fp, "EHLO $host", 250);
            if ($secure === 'tls') {
                self::cmd($fp, 'STARTTLS', 220);
                if (!stream_socket_enable_crypto($fp, true, STREAM_CRYPTO_METHOD_TLSv1_2_CLIENT | STREAM_CRYPTO_METHOD_TLSv1_3_CLIENT)) {
                    throw new \RuntimeException('STARTTLS failed');
                }
                self::cmd($fp, "EHLO $host", 250);
            }
            if (!empty($c['username'])) {
                self::cmd($fp, 'AUTH LOGIN', 334);
                self::cmd($fp, base64_encode($c['username']), 334);
                self::cmd($fp, base64_encode($c['password']), 235, true);
            }
            self::cmd($fp, "MAIL FROM:<$from>", 250);
            self::cmd($fp, "RCPT TO:<$to>", [250, 251]);
            self::cmd($fp, 'DATA', 354);

            $raw = '';
            foreach ($headers as $k => $v) {
                $raw .= "$k: $v\r\n";
            }
            $raw .= "\r\n" . $body;
            $raw = preg_replace('/^\./m', '..', str_replace(["\r\n", "\n"], ["\n", "\r\n"], $raw)); // dot-stuffing
            fwrite($fp, $raw . "\r\n.\r\n");
            self::expect($fp, 250);
            self::cmd($fp, 'QUIT', 221);
        } finally {
            fclose($fp);
        }
    }

    private static function cmd($fp, string $line, int|array $ok, bool $secret = false): string
    {
        fwrite($fp, $line . "\r\n");
        try {
            return self::expect($fp, $ok);
        } catch (\RuntimeException $e) {
            throw new \RuntimeException(($secret ? '[credentials]' : explode(' ', $line)[0]) . ' -> ' . $e->getMessage());
        }
    }

    private static function expect($fp, int|array $ok): string
    {
        $resp = '';
        while (($line = fgets($fp, 515)) !== false) {
            $resp .= $line;
            if (strlen($line) < 4 || $line[3] === ' ') break;   // last line of a multi-line reply
        }
        $code = (int) substr($resp, 0, 3);
        if (!in_array($code, (array) $ok, true)) {
            throw new \RuntimeException('SMTP error: ' . trim($resp));
        }
        return $resp;
    }

    private static function encodeName(string $name): string
    {
        return preg_match('/[^\x20-\x7E]/', $name) ? '=?UTF-8?B?' . base64_encode($name) . '?=' : '"' . addslashes($name) . '"';
    }

    // ------------------------------------------------------------------ HTML template

    private static function html(string $subject, string $text, ?string $url, ?string $label): string
    {
        $e = fn(string $s) => htmlspecialchars($s, ENT_QUOTES | ENT_HTML5, 'UTF-8');
        $paras = implode('', array_map(fn($p) => '<p style="margin:0 0 14px;line-height:1.55">' . nl2br($e($p)) . '</p>',
            preg_split('/\n{2,}/', trim($text))));
        $button = $url
            ? '<p style="margin:24px 0;text-align:center"><a href="' . $e($url) . '" style="background:#800020;background:linear-gradient(135deg,#800020,#e75480);color:#fff;text-decoration:none;padding:13px 28px;border-radius:999px;font-weight:bold;display:inline-block">' . $e($label ?? 'Open') . '</a></p>'
              . '<p style="font-size:12px;color:#7a5563;word-break:break-all">If the button does not work, copy this link:<br>' . $e($url) . '</p>'
            : '';
        return '<!doctype html><html><body style="margin:0;background:#fff6f9;font-family:Segoe UI,Arial,sans-serif;color:#2b0a17">'
            . '<table role="presentation" width="100%" cellpadding="0" cellspacing="0"><tr><td align="center" style="padding:24px 12px">'
            . '<table role="presentation" width="100%" style="max-width:520px;background:#fff;border-radius:16px;overflow:hidden;border:1px solid #f1d3dd">'
            . '<tr><td style="background:#800020;background:linear-gradient(135deg,#800020,#e75480);padding:20px 24px;color:#fff;font-family:Georgia,serif;font-size:22px;font-weight:bold">&#10084; Amour</td></tr>'
            . '<tr><td style="padding:24px"><h2 style="margin:0 0 16px;font-family:Georgia,serif;color:#5c0f2e">' . $e($subject) . '</h2>'
            . $paras . $button . '</td></tr>'
            . '<tr><td style="padding:14px 24px;background:#fde4ec;font-size:12px;color:#7a5563">Never share your password or send money to someone you met online.</td></tr>'
            . '</table></td></tr></table></body></html>';
    }
}

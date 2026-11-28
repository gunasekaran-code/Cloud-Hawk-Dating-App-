<?php
declare(strict_types=1);

namespace App;

final class Http
{
    public static function json(mixed $data, int $status = 200): never
    {
        http_response_code($status);
        header('Content-Type: application/json; charset=utf-8');
        echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR);
        exit;
    }

    /** Parse a JSON request body (max 64 KB). */
    public static function body(): array
    {
        $type = $_SERVER['CONTENT_TYPE'] ?? '';
        if (!str_starts_with(strtolower($type), 'application/json')) {
            throw new HttpException(415, 'Content-Type must be application/json');
        }
        $raw = file_get_contents('php://input', false, null, 0, 65536);
        if ($raw === '' || $raw === false) {
            return [];
        }
        try {
            $data = json_decode($raw, true, 16, JSON_THROW_ON_ERROR);
        } catch (\JsonException) {
            throw new HttpException(400, 'Invalid JSON body');
        }
        if (!is_array($data)) {
            throw new HttpException(400, 'Invalid JSON body');
        }
        return $data;
    }

    public static function clientIp(): string
    {
        // Do not trust X-Forwarded-For unless running behind a known proxy.
        return $_SERVER['REMOTE_ADDR'] ?? '0.0.0.0';
    }
}

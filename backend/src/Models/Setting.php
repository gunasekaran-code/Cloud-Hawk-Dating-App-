<?php
declare(strict_types=1);

namespace App\Models;

use App\Db;

/**
 * Table `app_settings`: settings admins can change in the panel.
 * Each one has a default in config.php; a row in the table overrides it.
 */
final class Setting
{
    /** name => [config section, min, max] — the only settings that can be changed */
    public const EDITABLE = [
        'superlikes_per_day' => ['features', 0, 50],
    ];

    /** @var array<string,string>|null loaded once per request */
    private static ?array $cache = null;

    public static function int(string $name): int
    {
        self::$cache ??= self::load();
        if (isset(self::$cache[$name])) {
            return (int) self::$cache[$name];
        }
        return self::default($name);
    }

    public static function default(string $name): int
    {
        $section = self::EDITABLE[$name][0] ?? 'features';
        return (int) (APP_CONFIG[$section][$name] ?? 0);
    }

    public static function set(string $name, int $value, int $adminId): void
    {
        [, $min, $max] = self::EDITABLE[$name];
        $value = max($min, min($max, $value));
        Db::run(
            'INSERT INTO app_settings (name, value, updated_by) VALUES (?, ?, ?)
             ON DUPLICATE KEY UPDATE value = VALUES(value), updated_by = VALUES(updated_by)',
            [$name, (string) $value, $adminId]
        );
        self::$cache = null;
    }

    /** Every editable setting with its current value, default and limits (for the admin page). */
    public static function all(): array
    {
        $out = [];
        foreach (self::EDITABLE as $name => [, $min, $max]) {
            $out[$name] = ['value' => self::int($name), 'default' => self::default($name), 'min' => $min, 'max' => $max];
        }
        return $out;
    }

    private static function load(): array
    {
        try {
            $rows = Db::all('SELECT name, value FROM app_settings');
        } catch (\Throwable) {
            return [];                       // table not migrated yet: fall back to config
        }
        return array_column($rows, 'value', 'name');
    }
}

<?php
declare(strict_types=1);

namespace App\Models;

use App\Db;

/** Table `photos`: profile photos. Position 0 is the main (primary) photo. */
final class Photo
{
    /** Rows in display order. */
    public static function forUser(int $uid): array
    {
        return Db::all('SELECT id, is_primary, position FROM photos WHERE user_id = ? ORDER BY position ASC, id ASC', [$uid]);
    }

    /** Photo ids in display order. */
    public static function order(int $uid): array
    {
        return array_map(fn($r) => (int) $r['id'], Db::all('SELECT id FROM photos WHERE user_id = ? ORDER BY position ASC, id ASC', [$uid]));
    }

    /** Re-numbers positions 0..n-1 in the given order; position 0 becomes the primary photo. */
    public static function applyOrder(int $uid, array $ids): void
    {
        foreach (array_values($ids) as $i => $id) {
            Db::run('UPDATE photos SET position = ?, is_primary = ? WHERE id = ? AND user_id = ?', [$i, $i === 0 ? 1 : 0, (int) $id, $uid]);
        }
    }

    public static function primaryId(int $uid): ?int
    {
        $r = Db::one('SELECT id FROM photos WHERE user_id = ? ORDER BY position ASC, id ASC LIMIT 1', [$uid]);
        return $r ? (int) $r['id'] : null;
    }

    public static function count(int $uid): int
    {
        return (int) Db::one('SELECT COUNT(*) c FROM photos WHERE user_id = ?', [$uid])['c'];
    }

    public static function hasAny(int $uid): bool
    {
        return (bool) Db::one('SELECT 1 FROM photos WHERE user_id = ? LIMIT 1', [$uid]);
    }

    /** Adds a photo at the end; the first one becomes primary. */
    public static function add(int $uid, string $fileName, int $position): void
    {
        Db::run('INSERT INTO photos (user_id, file_name, is_primary, position) VALUES (?, ?, ?, ?)', [$uid, $fileName, $position === 0 ? 1 : 0, $position]);
    }

    public static function find(int $photoId): ?array
    {
        return Db::one('SELECT user_id, file_name, is_primary FROM photos WHERE id = ?', [$photoId]);
    }

    public static function findOwned(int $photoId, int $uid): ?array
    {
        return Db::one('SELECT file_name, is_primary FROM photos WHERE id = ? AND user_id = ?', [$photoId, $uid]);
    }

    public static function deleteOwned(int $photoId, int $uid): void
    {
        Db::run('DELETE FROM photos WHERE id = ? AND user_id = ?', [$photoId, $uid]);
    }

    public static function delete(int $photoId): void
    {
        Db::run('DELETE FROM photos WHERE id = ?', [$photoId]);
    }

    /** After an admin removed the primary photo: make the oldest remaining one primary. */
    public static function promoteFirst(int $uid): void
    {
        Db::run('UPDATE photos SET is_primary = 1 WHERE user_id = ? ORDER BY id LIMIT 1', [$uid]);
    }

    /** File names of all of a member's photos (to delete the files with the account). */
    public static function fileNames(int $uid): array
    {
        return array_column(Db::all('SELECT file_name FROM photos WHERE user_id = ?', [$uid]), 'file_name');
    }

    public static function exportFor(int $uid): array
    {
        return Db::all('SELECT id, is_primary, created_at FROM photos WHERE user_id = ?', [$uid]);
    }
}

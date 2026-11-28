<?php
declare(strict_types=1);

namespace App;

/**
 * Small whitelist validator. Collects per-field errors and throws a 422
 * with all of them at once.
 */
final class Validator
{
    private array $errors = [];
    private array $clean = [];

    public function __construct(private array $data) {}

    private function raw(string $f): mixed
    {
        return $this->data[$f] ?? null;
    }

    private function fail(string $f, string $msg): self
    {
        $this->errors[$f] ??= $msg;
        return $this;
    }

    /** Trimmed string; strips control characters. */
    public function string(string $f, int $min, int $max, bool $required = true): self
    {
        $v = $this->raw($f);
        if ($v === null || $v === '') {
            if ($required) return $this->fail($f, 'This field is required');
            $this->clean[$f] = null;
            return $this;
        }
        if (!is_string($v)) return $this->fail($f, 'Must be text');
        $v = trim(preg_replace('/[\x00-\x09\x0B-\x1F\x7F]/u', '', $v) ?? '');
        if (!mb_check_encoding($v, 'UTF-8')) return $this->fail($f, 'Invalid characters');
        $len = mb_strlen($v);
        if ($len < $min) return $this->fail($f, "Must be at least $min characters");
        if ($len > $max) return $this->fail($f, "Must be at most $max characters");
        $this->clean[$f] = $v === '' ? null : $v;
        return $this;
    }

    public function email(string $f): self
    {
        $v = $this->raw($f);
        if (!is_string($v) || strlen($v) > 190 || !filter_var(trim($v), FILTER_VALIDATE_EMAIL)) {
            return $this->fail($f, 'Enter a valid email address');
        }
        $this->clean[$f] = strtolower(trim($v));
        return $this;
    }

    public function password(string $f): self
    {
        $v = $this->raw($f);
        if (!is_string($v) || strlen($v) < 8 || strlen($v) > 72) {
            return $this->fail($f, 'Password must be 8-72 characters');
        }
        if (!preg_match('/[A-Z]/', $v) || !preg_match('/[a-z]/', $v) || !preg_match('/\d/', $v)) {
            return $this->fail($f, 'Password needs upper-case, lower-case and a number');
        }
        $this->clean[$f] = $v;
        return $this;
    }

    public function enum(string $f, array $allowed): self
    {
        $v = $this->raw($f);
        if (!is_string($v) || !in_array($v, $allowed, true)) {
            return $this->fail($f, 'Invalid choice');
        }
        $this->clean[$f] = $v;
        return $this;
    }

    public function int(string $f, int $min, int $max): self
    {
        $v = $this->raw($f);
        if (is_string($v) && ctype_digit($v)) $v = (int) $v;
        if (!is_int($v) || $v < $min || $v > $max) {
            return $this->fail($f, "Must be a number between $min and $max");
        }
        $this->clean[$f] = $v;
        return $this;
    }

    /** Date (Y-m-d) whose age is between 18 and 100. */
    public function adultBirthDate(string $f): self
    {
        $v = $this->raw($f);
        $d = is_string($v) ? \DateTimeImmutable::createFromFormat('!Y-m-d', $v) : false;
        if (!$d || $d->format('Y-m-d') !== $v) return $this->fail($f, 'Enter a valid date');
        $age = $d->diff(new \DateTimeImmutable('today'))->y;
        if ($age < 18) return $this->fail($f, 'You must be 18 or older');
        if ($age > 100) return $this->fail($f, 'Enter a valid date');
        $this->clean[$f] = $v;
        return $this;
    }

    public function validate(): array
    {
        if ($this->errors) {
            throw new HttpException(422, 'Please fix the highlighted fields', $this->errors);
        }
        return $this->clean;
    }
}

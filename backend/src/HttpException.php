<?php
declare(strict_types=1);

namespace App;

class HttpException extends \RuntimeException
{
    public function __construct(public int $status, string $message, public array $fields = [])
    {
        parent::__construct($message, $status);
    }
}

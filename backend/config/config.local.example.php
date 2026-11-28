<?php
// Copy this file to config.local.php and fill in your real values.
// config.local.php is git-ignored and blocked from the web by .htaccess.
return [
    'env' => 'development',
    'db' => [
        'host' => '127.0.0.1',
        'port' => 3306,
        'name' => 'dating_app',
        'user' => 'dating_app',
        'pass' => 'Change_This_Str0ng_Password!',
    ],
    'session' => [
        'secure' => false, // TRUE in production (HTTPS)
    ],
];

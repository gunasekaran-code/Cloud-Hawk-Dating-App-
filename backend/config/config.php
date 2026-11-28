<?php
declare(strict_types=1);

/**
 * Default configuration. Do NOT put real secrets here.
 * Copy config.local.example.php -> config.local.php and override values there.
 */
$config = [
    'env' => 'development',            // 'production' hides error details

    'db' => [
        'host'    => '127.0.0.1',
        'port'    => 8889,             // Updated to port 8889
        'name'    => 'dating_app',
        'user'    => 'dating_app',
        'pass'    => 'anantha',            
        'charset' => 'utf8mb4',

        // ---- Automatic migrations ----
        'auto_migrate' => true,
        'migrate_user' => 'root',
        'migrate_pass' => 'root',
    ],

    // Origins allowed to call the API from a browser (CORS).
    'allowed_origins' => [
        'http://localhost:4200',
    ],

    'session' => [
        'name'     => 'DATINGSESSID',
        'lifetime' => 60 * 60 * 24 * 30,   // 30 days
        'secure'   => false,               // set TRUE when served over HTTPS
    ],

    'uploads' => [
        'dir'        => __DIR__ . '/../storage/uploads',
        'max_bytes'  => 5 * 1024 * 1024,   // 5 MB
        'max_photos' => 6,
    ],

    'rate_limits' => [
        // [max attempts, window in seconds]
        'login'       => [5, 15 * 60],
        'admin_login' => [3, 30 * 60],     // stricter for admins
        'register'    => [5, 60 * 60],
        'message'     => [30, 60],
        'upload'      => [20, 60 * 60],
        'report'      => [10, 24 * 60 * 60],
        'email'       => [3, 60 * 60],     // password-reset / verification emails
    ],

    // Public URL of the Angular app
    'app_url' => 'http://localhost:4200',

    'mail' => [
        'driver' => 'smtp',
        'from'   => 'cloudhawk001@gmail.com',   
        'name'   => 'Amour',
        'smtp'   => [
            'host'       => 'smtp.gmail.com',
            'port'       => 587,
            'encryption' => 'tls',      
            'username'   => '',         
            'password'   => '',         
        ],
    ],

    'store' => [
        'mode'        => 'demo',
        'boost_hours' => 24,
        'superlikes'  => [   
            50 => 62000,
            20 => 31000,
            5  => 18000,
        ],
        'boosts' => [
            10 => 44900,
            3  => 14900,
            1  => 6900,
        ],
    ],

    'features' => [
        'superlikes_per_day' => 3,
        'safety_first_messages' => 10,
    ],
];

$local = __DIR__ . '/config.local.php';
if (is_file($local)) {
    $config = array_replace_recursive($config, require $local);
}

return $config;
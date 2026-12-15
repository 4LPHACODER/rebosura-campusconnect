<?php

$allowedOrigins = array_map('trim', explode(',', (string) env('CORS_ALLOWED_ORIGINS', '')));

// Accept exact origins only. The CORS library treats a wildcard as an open allowlist.
$allowedOrigins = array_values(array_filter(
    $allowedOrigins,
    static fn (string $origin): bool => $origin !== '' && ! str_contains($origin, '*'),
));

return [
    'paths' => ['api/*'],
    'allowed_methods' => ['GET', 'HEAD', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    'allowed_origins' => $allowedOrigins,
    'allowed_origins_patterns' => env('APP_ENV', 'production') === 'local'
        ? ['#^https?://(?:localhost|127\.0\.0\.1)(?::[0-9]+)?$#']
        : [],
    'allowed_headers' => ['Accept', 'Authorization', 'Content-Type', 'X-Requested-With'],
    'exposed_headers' => [],
    'max_age' => 600,
    'supports_credentials' => false,
];

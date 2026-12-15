<?php
require __DIR__ . '/../vendor/autoload.php';
$app = require_once __DIR__ . '/../bootstrap/app.php';
$kernel = $app->make(Illuminate\Contracts\Console\Kernel::class);
$kernel->bootstrap();

App\Models\Notification::whereIn('id', [1, 2])->update(['is_read' => false, 'read_at' => null]);
echo "Reset 2 notifications to unread. Total unread: " . App\Models\Notification::where('is_read', false)->count() . PHP_EOL;

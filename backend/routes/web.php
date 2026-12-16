<?php

use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Route;

$serveWebApp = function () {
    $webIndex = public_path('web/index.html');

    if (File::exists($webIndex)) {
        return response()->file($webIndex);
    }

    return view('welcome');
};

Route::get('/', $serveWebApp);

Route::fallback(function () use ($serveWebApp) {
    if (request()->is('api/*')) {
        return response()->json([
            'success' => false,
            'message' => 'Endpoint not found.',
        ], 404);
    }

    $path = ltrim(request()->path(), '/');
    if ($path !== '' && ! str_contains($path, '..')) {
        $asset = public_path('web/' . $path);
        if (File::isFile($asset)) {
            $mime = match (pathinfo($asset, PATHINFO_EXTENSION)) {
                'js' => 'application/javascript',
                'css' => 'text/css',
                'json' => 'application/json',
                'wasm' => 'application/wasm',
                'png' => 'image/png',
                'svg' => 'image/svg+xml',
                'ico' => 'image/x-icon',
                'ttf' => 'font/ttf',
                'otf' => 'font/otf',
                'woff' => 'font/woff',
                'woff2' => 'font/woff2',
                default => File::mimeType($asset) ?: 'application/octet-stream',
            };

            return response()->file($asset, ['Content-Type' => $mime]);
        }
    }

    return $serveWebApp();
});

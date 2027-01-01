<?php

use App\Http\Controllers\Api\AccountController;
use App\Http\Controllers\Api\GoogleAuthController;
use App\Http\Controllers\Api\SyncController;
use Illuminate\Support\Facades\Route;

Route::post('/auth/google', [GoogleAuthController::class, 'store']);

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/me', [AccountController::class, 'show']);
    Route::post('/logout', [AccountController::class, 'destroy']);
    Route::post('/sync', SyncController::class);
});
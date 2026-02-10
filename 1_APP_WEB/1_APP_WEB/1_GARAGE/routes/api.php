<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\InterventionController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\ClientController;
use App\Http\Controllers\Api\VoitureController;
use App\Http\Controllers\Api\ReparationController;
use App\Http\Controllers\Api\TableController;
use App\Http\Controllers\Api\ReparationEtatController;

Route::apiResource('interventions', InterventionController::class);
Route::get('/reparations/client/{clientId}', [ReparationController::class, 'getByClients']);
Route::post('/auth/login', [AuthController::class, 'login']);
Route::post('/auth/logout', [AuthController::class, 'logout']);
Route::get('/auth/me', [AuthController::class, 'me']);
Route::put('/auth/change-password', [AuthController::class, 'changePassword']);
Route::apiResource('clients', ClientController::class);
Route::apiResource('voitures', VoitureController::class);
Route::apiResource('reparations', ReparationController::class);
Route::apiResource('reparations-etats', ReparationEtatController::class);
Route::apiResource('tables', TableController::class);



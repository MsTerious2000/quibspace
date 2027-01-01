<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Firebase\JWT\JWT;
use Google\Client;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class GoogleAuthController extends Controller
{
    public function store(Request $request)
    {
        $validated = $request->validate([
            'id_token' => ['required', 'string', 'max:8192'],
        ]);
        $clientId = config('services.google.client_id');
        if (! is_string($clientId) || $clientId === '') {
            return response()->json([
                'message' => 'Google sign-in is not configured on the server.',
            ], 503);
        }

        // Tolerate a little clock drift between this server and Google.
        JWT::$leeway = 60;

        $claims = (new Client(['client_id' => $clientId]))
            ->verifyIdToken($validated['id_token']);
        if (
            ! is_array($claims)
            || ! isset($claims['sub'], $claims['email'], $claims['name'])
            || ! filter_var($claims['email'], FILTER_VALIDATE_EMAIL)
            || ! in_array($claims['email_verified'] ?? false, [true, 'true', 1, '1'], true)
        ) {
            return response()->json([
                'message' => 'The Google ID token is invalid or its email is unverified.',
            ], 401);
        }

        $user = User::query()->where('google_id', $claims['sub'])->first();
        if ($user === null) {
            $user = User::query()->where('email', $claims['email'])->first();
            if ($user !== null && $user->google_id !== null) {
                return response()->json([
                    'message' => 'This email is already linked to another Google account.',
                ], 409);
            }
        }

        $user ??= new User([
            'password' => Str::random(64),
        ]);
        $user->forceFill([
            'name' => $claims['name'],
            'email' => $claims['email'],
            'google_id' => $claims['sub'],
            'avatar_url' => $claims['picture'] ?? null,
            'email_verified_at' => $user->email_verified_at ?? now(),
        ])->save();

        $token = $user->createToken('quibspace-mobile')->plainTextToken;

        return response()->json([
            'token' => $token,
            ...$this->userPayload($user),
        ]);
    }

    private function userPayload(User $user): array
    {
        return [
            'user_id' => $user->id,
            'google_id' => $user->google_id,
            'name' => $user->name,
            'email' => $user->email,
            'avatar_url' => $user->avatar_url,
            'is_pro' => (bool) $user->is_pro,
        ];
    }
}

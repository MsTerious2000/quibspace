<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsureProMember
{
    /**
     * Handle an incoming request.
     *
     * @param  Closure(Request): (Response)  $next
     */
    public function handle(Request $request, Closure $next): Response
    {
        if (! $request->user()?->is_pro) {
            return response()->json([
                'code' => 'pro_required',
                'message' => 'Cloud sync is available to QuibSpace Pro members.',
            ], 403);
        }

        return $next($request);
    }
}

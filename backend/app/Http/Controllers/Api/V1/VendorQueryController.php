<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreVendorQueryRequest;
use App\Http\Resources\VendorQueryResource;
use App\Models\Vendor;
use App\Models\VendorQuery;
use App\Services\VendorQueries\VendorQueryService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/**
 * A buyer's WhatsApp queries to vendors: send one, and see what was sent.
 */
class VendorQueryController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $queries = VendorQuery::query()
            ->whereBelongsTo($request->user())
            ->with('vendor')
            ->latest('id')
            ->limit(50)
            ->get();

        return VendorQueryResource::collection($queries);
    }

    public function store(StoreVendorQueryRequest $request, VendorQueryService $queries): JsonResponse
    {
        $vendors = Vendor::query()->active()->whereKey($request->validated('vendor_ids'))->orderBy('id')->get();

        $sent = $queries->send(
            $request->user(),
            $vendors,
            $request->items(),
            $request->validated('budget'),
            $request->validated('message'),
        );

        $delivered = $sent->where('status', VendorQuery::Sent)->count();

        return response()->json([
            'message' => match (true) {
                $delivered === $sent->count() => $delivered === 1 ? 'Query sent on WhatsApp' : "Query sent to {$delivered} vendors on WhatsApp",
                $delivered === 0 => "We couldn't send the query on WhatsApp. Try again in a moment",
                default => "Sent to {$delivered} of {$sent->count()} vendors",
            },
            'data' => VendorQueryResource::collection($sent),
        ], 201);
    }
}

<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Vendor;
use Illuminate\Http\JsonResponse;

/**
 * The vendors a buyer can send a query to. Their numbers stay private.
 */
class VendorController extends Controller
{
    public function __invoke(): JsonResponse
    {
        $vendors = Vendor::query()->active()->orderBy('id')->get(['id', 'name', 'area']);

        return response()->json(['data' => $vendors]);
    }
}

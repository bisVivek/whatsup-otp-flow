<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Vendor;
use Illuminate\Http\JsonResponse;

/**
 * The stores a buyer can send a query to, with the WhatsApp number each
 * query goes to.
 */
class VendorController extends Controller
{
    public function __invoke(): JsonResponse
    {
        $vendors = Vendor::query()->active()->orderBy('id')->get(['id', 'name', 'area', 'phone']);

        return response()->json(['data' => $vendors]);
    }
}

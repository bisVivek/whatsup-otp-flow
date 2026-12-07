<?php

namespace App\Http\Resources;

use App\Models\VendorQuery;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin VendorQuery
 */
class VendorQueryResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'batch' => $this->batch,
            'vendor' => [
                'id' => $this->vendor->id,
                'name' => $this->vendor->name,
                'area' => $this->vendor->area,
            ],
            'items' => $this->items,
            'budget' => $this->budget,
            'message' => $this->message,
            'status' => $this->status,
            'sent_at' => $this->created_at?->toIso8601String(),
        ];
    }
}

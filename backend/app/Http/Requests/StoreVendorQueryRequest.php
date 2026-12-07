<?php

namespace App\Http\Requests;

use Illuminate\Contracts\Validation\ValidationRule;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * A query to one vendor (single) or several (bulk), about one or more items.
 */
class StoreVendorQueryRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, ValidationRule|array<mixed>|string>
     */
    public function rules(): array
    {
        return [
            'vendor_ids' => ['required', 'array', 'min:1', 'max:'.config('vendor_queries.max_vendors')],
            'vendor_ids.*' => ['integer', 'distinct', Rule::exists('vendors', 'id')->where('is_active', true)],
            'items' => ['required', 'array', 'min:1', 'max:'.config('vendor_queries.max_items')],
            'items.*.name' => ['required', 'string', 'max:80'],
            'items.*.quantity' => ['required', 'integer', 'min:1', 'max:10000'],
            'items.*.unit' => ['nullable', 'string', 'max:20'],
            'budget' => ['nullable', 'integer', 'min:1', 'max:10000000'],
            'message' => ['nullable', 'string', 'max:500'],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'vendor_ids.required' => 'Pick at least one vendor',
            'vendor_ids.*.exists' => 'That vendor is no longer taking queries',
            'items.required' => 'Add at least one item',
        ];
    }

    /**
     * @return list<array{name: string, quantity: int, unit: ?string}>
     */
    public function items(): array
    {
        return array_values(array_map(fn (array $item): array => [
            'name' => trim((string) $item['name']),
            'quantity' => (int) $item['quantity'],
            'unit' => filled($item['unit'] ?? null) ? trim((string) $item['unit']) : null,
        ], $this->validated('items')));
    }
}

<?php

namespace App\Services\VendorQueries;

/**
 * One query, ready to send: as free text, and as the five body params of
 * the `vendor_query` WhatsApp template (buyer, WhatsApp, items, budget,
 * note). Params are single lines and never empty, as WhatsApp requires.
 */
final readonly class QueryMessage
{
    /**
     * @param  array{0: string, 1: string, 2: string, 3: string, 4: string}  $params
     */
    public function __construct(
        public string $text,
        public array $params,
    ) {}
}

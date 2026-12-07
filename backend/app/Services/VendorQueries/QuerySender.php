<?php

namespace App\Services\VendorQueries;

use RuntimeException;

/**
 * Delivers a query to a vendor on WhatsApp. Picked by
 * `vendor_queries.sender`.
 */
interface QuerySender
{
    /**
     * @param  string  $phone  Normalized, e.g. 919876543210.
     * @return string|null WhatsApp's message id, when there is one.
     *
     * @throws RuntimeException When the message did not go out.
     */
    public function send(string $phone, QueryMessage $message): ?string;
}

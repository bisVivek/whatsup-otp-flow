<?php

namespace App\Services\VendorQueries;

use Illuminate\Support\Facades\Log;

/**
 * Writes the query to the log instead of sending it. For local development.
 */
class LogQuerySender implements QuerySender
{
    public function send(string $phone, QueryMessage $message): ?string
    {
        Log::info("WhatsApp query for +{$phone}:\n{$message->text}");

        return null;
    }
}

<?php

namespace App\Services\VendorQueries;

use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Http;
use RuntimeException;

/**
 * Sends the query on WhatsApp through the AMICA panel, with the same
 * settings as sign in codes (`services.amica_whatsapp`).
 *
 * With `query_template` set it goes as that approved template, which
 * reaches any vendor. Without, as a text message (AMICA takes `text` as a
 * plain string), which WhatsApp only delivers to vendors who messaged the
 * business in the last 24 hours.
 */
class AmicaQuerySender implements QuerySender
{
    public function send(string $phone, QueryMessage $message): ?string
    {
        $config = (array) config('services.amica_whatsapp');

        if (blank($config['api_key'] ?? null) || blank($config['send_path'] ?? null)) {
            throw new RuntimeException('AMICA WhatsApp is not configured. Set AMICA_WHATSAPP_API_KEY and AMICA_WHATSAPP_SEND_PATH.');
        }

        $template = $config['query_template'] ?? null;
        $content = filled($template)
            ? ['type' => 'template', 'template' => [
                'name' => (string) $template,
                'language' => (string) ($config['query_language'] ?? $config['language'] ?? 'en'),
                'params' => $message->params,
            ]]
            : ['type' => 'text', 'text' => $message->text];

        try {
            $response = Http::baseUrl((string) $config['base_url'])
                ->withToken((string) $config['api_key'])
                ->acceptJson()
                ->connectTimeout(5)
                ->timeout((int) ($config['timeout'] ?? 10))
                ->post((string) $config['send_path'], [
                    'messaging_product' => 'whatsapp',
                    'recipient_type' => 'individual',
                    'to' => '+'.$phone,
                    ...$content,
                ]);
        } catch (ConnectionException $e) {
            throw new RuntimeException('Could not reach AMICA WhatsApp', previous: $e);
        }

        $messageId = $response->json('data.message_id');

        if (! $response->successful() || blank($messageId)) {
            throw new RuntimeException("AMICA WhatsApp refused the query ({$response->status()}): ".mb_substr($response->body(), 0, 500));
        }

        return (string) $messageId;
    }
}

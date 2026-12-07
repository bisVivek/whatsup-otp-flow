<?php

namespace App\Services\Auth;

use App\Exceptions\LoginCodeDeliveryException;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Response;
use Illuminate\Support\Facades\Http;

/**
 * Sends the code as an approved WhatsApp authentication template straight
 * through Meta's WhatsApp Cloud API, with no panel in between.
 *
 * Settings live in `services.meta_whatsapp`. Authentication templates have
 * a "Copy code" button whose URL ends in `{{1}}`; the Cloud API needs the
 * code for both the body's {{1}} and that button, which is why this sender
 * exists next to {@see AmicaWhatsAppSender}: AMICA's API cannot fill the
 * button.
 *
 * Not retried: a resend would deliver a second message.
 */
class MetaWhatsAppSender implements LoginCodeSender
{
    public function send(string $phone, #[\SensitiveParameter] string $code, int $minutes): void
    {
        $config = (array) config('services.meta_whatsapp');

        if (blank($config['access_token'] ?? null) || blank($config['phone_number_id'] ?? null)) {
            throw new LoginCodeDeliveryException(
                'Meta WhatsApp is not configured. Set META_WHATSAPP_ACCESS_TOKEN and META_WHATSAPP_PHONE_NUMBER_ID.',
            );
        }

        try {
            $response = Http::baseUrl(rtrim((string) $config['graph_url'], '/').'/'.$config['graph_version'])
                ->withToken((string) $config['access_token'])
                ->acceptJson()
                ->connectTimeout(5)
                ->timeout((int) ($config['timeout'] ?? 10))
                ->post($config['phone_number_id'].'/messages', $this->payload($phone, $code, $config));
        } catch (ConnectionException $e) {
            throw new LoginCodeDeliveryException('Could not reach Meta WhatsApp', ['phone' => $phone], $e);
        }

        if (! $this->accepted($response)) {
            throw new LoginCodeDeliveryException('Meta WhatsApp refused the message', [
                'phone' => $phone,
                'status' => $response->status(),
                'body' => mb_substr($response->body(), 0, 1000),
            ]);
        }
    }

    /**
     * @param  array<string, mixed>  $config
     * @return array<string, mixed>
     */
    private function payload(string $phone, #[\SensitiveParameter] string $code, array $config): array
    {
        return [
            'messaging_product' => 'whatsapp',
            'recipient_type' => 'individual',
            'to' => $phone,
            'type' => 'template',
            'template' => [
                'name' => (string) $config['template'],
                'language' => ['code' => (string) $config['language']],
                'components' => [
                    [
                        'type' => 'body',
                        'parameters' => [['type' => 'text', 'text' => $code]],
                    ],
                    [
                        'type' => 'button',
                        'sub_type' => 'url',
                        'index' => '0',
                        'parameters' => [['type' => 'text', 'text' => $code]],
                    ],
                ],
            ],
        ];
    }

    /**
     * Meta answers with the new message's id; anything else is a refusal.
     */
    private function accepted(Response $response): bool
    {
        return $response->successful() && filled($response->json('messages.0.id'));
    }
}

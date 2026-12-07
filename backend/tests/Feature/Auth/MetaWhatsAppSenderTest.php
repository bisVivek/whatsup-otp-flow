<?php

namespace Tests\Feature\Auth;

use App\Exceptions\LoginCodeDeliveryException;
use App\Models\User;
use App\Services\Auth\LoginCodeSender;
use App\Services\Auth\MetaWhatsAppSender;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class MetaWhatsAppSenderTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        Http::preventStrayRequests();
        config([
            'otp.sender' => 'meta',
            'otp.test_accounts' => [],
            'services.meta_whatsapp' => [
                'graph_url' => 'https://graph.facebook.com',
                'graph_version' => 'v23.0',
                'phone_number_id' => '1234567890',
                'access_token' => 'test-token',
                'template' => 'login_otp',
                'language' => 'en',
                'timeout' => 10,
            ],
        ]);
    }

    public function test_the_meta_sender_is_used_when_configured(): void
    {
        $this->assertInstanceOf(MetaWhatsAppSender::class, app(LoginCodeSender::class));
    }

    public function test_a_code_request_sends_the_otp_template_to_meta(): void
    {
        Http::fake(['graph.facebook.com/*' => Http::response(['messages' => [['id' => 'wamid.1']]])]);
        User::factory()->create(['phone' => '919876543210']);

        $this->postJson('/api/v1/auth/otp/request', ['phone' => '9876543210'])->assertOk();

        Http::assertSent(function (Request $request): bool {
            $code = $request['template']['components'][0]['parameters'][0]['text'];

            return $request->url() === 'https://graph.facebook.com/v23.0/1234567890/messages'
                && $request->hasHeader('Authorization', 'Bearer test-token')
                && $request['messaging_product'] === 'whatsapp'
                && $request['to'] === '919876543210'
                && $request['type'] === 'template'
                && $request['template']['name'] === 'login_otp'
                && $request['template']['language']['code'] === 'en'
                && preg_match('/^\d{6}$/', $code) === 1
                && $request['template']['components'][1]['sub_type'] === 'url'
                && $request['template']['components'][1]['parameters'][0]['text'] === $code;
        });
    }

    public function test_an_error_status_is_a_delivery_failure(): void
    {
        Http::fake(['graph.facebook.com/*' => Http::response(['error' => ['message' => 'Invalid OAuth access token', 'code' => 190]], 401)]);

        $this->expectException(LoginCodeDeliveryException::class);

        (new MetaWhatsAppSender)->send('919876543210', '123456', 5);
    }

    public function test_a_200_without_a_message_id_is_a_delivery_failure(): void
    {
        Http::fake(['graph.facebook.com/*' => Http::response(['messaging_product' => 'whatsapp'])]);

        $this->expectException(LoginCodeDeliveryException::class);

        (new MetaWhatsAppSender)->send('919876543210', '123456', 5);
    }

    public function test_an_unreachable_api_is_a_delivery_failure(): void
    {
        Http::fake(['graph.facebook.com/*' => Http::failedConnection()]);

        $this->expectException(LoginCodeDeliveryException::class);

        (new MetaWhatsAppSender)->send('919876543210', '123456', 5);
    }

    public function test_missing_credentials_fail_without_calling_out(): void
    {
        config(['services.meta_whatsapp.access_token' => null]);

        $this->expectException(LoginCodeDeliveryException::class);

        (new MetaWhatsAppSender)->send('919876543210', '123456', 5);
    }
}

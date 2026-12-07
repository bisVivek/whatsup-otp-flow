<?php

namespace Tests\Feature\Auth;

use App\Exceptions\LoginCodeDeliveryException;
use App\Models\User;
use App\Services\Auth\AmicaWhatsAppSender;
use App\Services\Auth\LoginCodeSender;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Tests\TestCase;

class AmicaWhatsAppSenderTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        Http::preventStrayRequests();
        config([
            'otp.sender' => 'amica',
            'otp.test_accounts' => [],
            'services.amica_whatsapp' => [
                'base_url' => 'https://chat.growwithamica.com',
                'send_path' => '/api/whatsapp/send-template',
                'api_key' => 'test-key',
                'template' => 'login_otp',
                'language' => 'en',
                'timeout' => 10,
            ],
        ]);
    }

    public function test_the_amica_sender_is_used_when_configured(): void
    {
        $this->assertInstanceOf(AmicaWhatsAppSender::class, app(LoginCodeSender::class));
    }

    public function test_a_code_request_sends_the_otp_template_to_amica(): void
    {
        Http::fake(['chat.growwithamica.com/*' => Http::response(['data' => ['message_id' => 'wamid.1', 'to' => '919876543210', 'type' => 'template']])]);
        User::factory()->create(['phone' => '919876543210']);

        $this->postJson('/api/v1/auth/otp/request', ['phone' => '9876543210'])->assertOk();

        Http::assertSent(function (Request $request): bool {
            $code = $request['template']['params'][0];

            return $request->url() === 'https://chat.growwithamica.com/api/whatsapp/send-template'
                && $request->hasHeader('Authorization', 'Bearer test-key')
                && $request['to'] === '+919876543210'
                && $request['type'] === 'template'
                && $request['template']['name'] === 'login_otp'
                && $request['template']['language'] === 'en'
                && preg_match('/^\d{6}$/', $code) === 1
                && $request['template']['params'] === [$code];
        });
    }

    public function test_an_error_status_is_a_delivery_failure(): void
    {
        Http::fake(['chat.growwithamica.com/*' => Http::response(['error' => 'Invalid token'], 401)]);

        $this->expectException(LoginCodeDeliveryException::class);

        (new AmicaWhatsAppSender)->send('919876543210', '123456', 5);
    }

    public function test_a_200_without_a_message_id_is_a_delivery_failure(): void
    {
        Http::fake(['chat.growwithamica.com/*' => Http::response(['success' => false, 'message' => 'Template not approved'])]);

        $this->expectException(LoginCodeDeliveryException::class);

        (new AmicaWhatsAppSender)->send('919876543210', '123456', 5);
    }

    public function test_an_accepted_message_logs_its_id_without_the_code(): void
    {
        Http::fake(['chat.growwithamica.com/*' => Http::response(['data' => ['message_id' => 'wamid.1', 'text' => '123456']])]);
        Log::spy();

        (new AmicaWhatsAppSender)->send('919876543210', '123456', 5);

        Log::shouldHaveReceived('info')->once()->with('AMICA WhatsApp accepted the message', [
            'phone' => '919876543210',
            'message_id' => 'wamid.1',
        ]);
    }

    public function test_a_refusal_reports_the_answer_without_the_code(): void
    {
        Http::fake(['chat.growwithamica.com/*' => Http::response('Bad params: 123456', 400)]);

        try {
            (new AmicaWhatsAppSender)->send('919876543210', '123456', 5);
            $this->fail('The refusal was not reported.');
        } catch (LoginCodeDeliveryException $e) {
            $this->assertSame('Bad params: ******', $e->context()['body']);
        }
    }

    public function test_an_unreachable_panel_is_a_delivery_failure(): void
    {
        Http::fake(['chat.growwithamica.com/*' => Http::failedConnection()]);

        $this->expectException(LoginCodeDeliveryException::class);

        (new AmicaWhatsAppSender)->send('919876543210', '123456', 5);
    }

    public function test_missing_credentials_fail_without_calling_out(): void
    {
        config(['services.amica_whatsapp.api_key' => null]);

        $this->expectException(LoginCodeDeliveryException::class);

        (new AmicaWhatsAppSender)->send('919876543210', '123456', 5);
    }
}

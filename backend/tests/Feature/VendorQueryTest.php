<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorQuery;
use Database\Seeders\VendorSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class VendorQueryTest extends TestCase
{
    use RefreshDatabase;

    private User $buyer;

    protected function setUp(): void
    {
        parent::setUp();

        Http::preventStrayRequests();
        config([
            'vendor_queries.sender' => 'amica',
            'services.amica_whatsapp' => [
                'base_url' => 'https://chat.growwithamica.com',
                'send_path' => '/api/v1/messages',
                'api_key' => 'test-key',
                'timeout' => 10,
            ],
        ]);

        $this->buyer = User::factory()->create(['name' => 'Asha Rao', 'phone' => '919876543210']);
    }

    /**
     * @return array<string, mixed>
     */
    private function payload(array $vendorIds, array $overrides = []): array
    {
        return [
            'vendor_ids' => $vendorIds,
            'items' => [['name' => 'Alphonso mango', 'quantity' => 20, 'unit' => '1 kg']],
            'budget' => 6000,
            'message' => 'Need them by Friday',
            ...$overrides,
        ];
    }

    public function test_buyers_see_active_stores_with_their_whatsapp_numbers(): void
    {
        $vendor = Vendor::factory()->create(['name' => "Vivek's Store", 'phone' => '919811111111']);
        Vendor::factory()->inactive()->create();
        Sanctum::actingAs($this->buyer);

        $this->getJson('/api/v1/vendors')
            ->assertOk()
            ->assertExactJson(['data' => [[
                'id' => $vendor->id,
                'name' => "Vivek's Store",
                'area' => $vendor->area,
                'phone' => '919811111111',
            ]]]);
    }

    public function test_the_seeder_names_stores_by_number_and_leaves_them_alone_without_numbers(): void
    {
        $old = Vendor::factory()->create(['name' => 'Green Valley Wholesale', 'phone' => '919811111111']);

        config(['vendor_queries.demo_vendor_phones' => ['919811111111', '919822222222']]);
        $this->seed(VendorSeeder::class);

        $this->assertSame("Vivek's Store", $old->fresh()->name);
        $this->assertSame('Deepak Store', Vendor::where('phone', '919822222222')->value('name'));
        $this->assertSame(2, Vendor::count());

        config(['vendor_queries.demo_vendor_phones' => []]);
        $this->seed(VendorSeeder::class);

        $this->assertSame(['919811111111', '919822222222'], Vendor::orderBy('id')->pluck('phone')->all());
    }

    public function test_a_single_query_goes_to_the_vendor_on_whatsapp(): void
    {
        Http::fake(['chat.growwithamica.com/*' => Http::response(['data' => ['message_id' => 'wamid.1']])]);
        $vendor = Vendor::factory()->create(['phone' => '919811111111']);
        Sanctum::actingAs($this->buyer);

        $this->postJson('/api/v1/queries', $this->payload([$vendor->id]))
            ->assertCreated()
            ->assertJsonPath('message', 'Query sent on WhatsApp')
            ->assertJsonPath('data.0.vendor.id', $vendor->id)
            ->assertJsonPath('data.0.status', 'sent')
            ->assertJsonPath('data.0.items.0.name', 'Alphonso mango');

        Http::assertSent(fn (Request $request): bool => $request->url() === 'https://chat.growwithamica.com/api/v1/messages'
            && $request->hasHeader('Authorization', 'Bearer test-key')
            && $request['to'] === '+919811111111'
            && $request['type'] === 'text'
            && str_contains($request['text'], 'Buyer: *Asha Rao*')
            && str_contains($request['text'], '• Alphonso mango: 20 × 1 kg')
            && str_contains($request['text'], 'Budget: ₹6,000')
            && str_contains($request['text'], 'Note: Need them by Friday')
            && str_contains($request['text'], 'https://wa.me/919876543210'));

        $this->assertDatabaseHas('vendor_queries', [
            'user_id' => $this->buyer->id,
            'vendor_id' => $vendor->id,
            'status' => 'sent',
            'whatsapp_message_id' => 'wamid.1',
        ]);
    }

    public function test_a_bulk_query_goes_to_every_vendor_and_records_each_result(): void
    {
        $green = Vendor::factory()->create(['phone' => '919811111111']);
        $fresh = Vendor::factory()->create(['phone' => '919822222222']);
        Http::fake(function (Request $request) {
            return $request['to'] === '+919811111111'
                ? Http::response(['data' => ['message_id' => 'wamid.ok']])
                : Http::response(['error' => ['code' => 'bad_request']], 400);
        });
        Sanctum::actingAs($this->buyer);

        $response = $this->postJson('/api/v1/queries', $this->payload([$green->id, $fresh->id], [
            'items' => [
                ['name' => 'Alphonso mango', 'quantity' => 20, 'unit' => '1 kg'],
                ['name' => 'Farm milk', 'quantity' => 30, 'unit' => '1 L'],
            ],
        ]));

        $response->assertCreated()
            ->assertJsonPath('message', 'Sent to 1 of 2 vendors')
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.status', 'sent')
            ->assertJsonPath('data.1.status', 'failed');
        $this->assertSame($response->json('data.0.batch'), $response->json('data.1.batch'));
        Http::assertSentCount(2);
        Http::assertSent(fn (Request $request): bool => str_contains($request['text'], '• Farm milk: 30 × 1 L'));
    }

    public function test_a_query_needs_an_active_vendor_and_an_item(): void
    {
        $inactive = Vendor::factory()->inactive()->create();
        Sanctum::actingAs($this->buyer);

        $this->postJson('/api/v1/queries', $this->payload([$inactive->id], ['items' => []]))
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['vendor_ids.0', 'items']);

        Http::assertNothingSent();
        $this->assertDatabaseCount('vendor_queries', 0);
    }

    public function test_buyers_list_only_their_own_queries(): void
    {
        Http::fake(['chat.growwithamica.com/*' => Http::response(['data' => ['message_id' => 'wamid.1']])]);
        $vendor = Vendor::factory()->create();
        Sanctum::actingAs(User::factory()->create(['phone' => '919000000009']));
        $this->postJson('/api/v1/queries', $this->payload([$vendor->id]))->assertCreated();

        Sanctum::actingAs($this->buyer);
        $this->postJson('/api/v1/queries', $this->payload([$vendor->id], ['message' => 'Mine']))->assertCreated();

        $this->getJson('/api/v1/queries')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.message', 'Mine');
        $this->assertSame(2, VendorQuery::count());
    }

    public function test_with_a_query_template_the_query_goes_as_that_template(): void
    {
        config(['services.amica_whatsapp.query_template' => 'vendor_query', 'services.amica_whatsapp.query_language' => 'en_US']);
        Http::fake(['chat.growwithamica.com/*' => Http::response(['data' => ['message_id' => 'wamid.t']])]);
        $vendor = Vendor::factory()->create(['phone' => '919811111111']);
        Sanctum::actingAs($this->buyer);

        $this->postJson('/api/v1/queries', $this->payload([$vendor->id], [
            'items' => [
                ['name' => 'Alphonso mango', 'quantity' => 5, 'unit' => '1 kg'],
                ['name' => 'Farm milk', 'quantity' => 10, 'unit' => '1 L'],
            ],
            'budget' => null,
            'message' => "Leave at the gate\n\n  ring twice",
        ]))->assertCreated()->assertJsonPath('data.0.status', 'sent');

        Http::assertSent(fn (Request $request): bool => $request['to'] === '+919811111111'
            && $request['type'] === 'template'
            && ! isset($request['text'])
            && $request['template']['name'] === 'vendor_query'
            && $request['template']['language'] === 'en_US'
            && $request['template']['params'] === [
                'Asha Rao',
                '+919876543210',
                'Alphonso mango 5 x 1 kg, Farm milk 10 x 1 L',
                'Not given',
                'Leave at the gate ring twice',
            ]);
    }

    public function test_guests_cannot_send_queries(): void
    {
        $this->postJson('/api/v1/queries', $this->payload([1]))->assertUnauthorized();
    }
}

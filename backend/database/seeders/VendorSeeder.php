<?php

namespace Database\Seeders;

use App\Models\Vendor;
use Illuminate\Database\Seeder;

/**
 * Two demo grocery vendors. Their WhatsApp numbers come from
 * QUERY_DEMO_VENDOR_PHONES. Without it, new vendors get placeholders nobody
 * owns and existing ones keep the number they have, so a deploy without
 * the variable doesn't undo a number set elsewhere.
 */
class VendorSeeder extends Seeder
{
    public function run(): void
    {
        $phones = config('vendor_queries.demo_vendor_phones');

        $vendors = [
            ['name' => 'Green Valley Wholesale', 'area' => 'Azadpur Mandi, Delhi', 'placeholder' => '910000000001'],
            ['name' => 'FreshKart Traders', 'area' => 'Okhla, Delhi', 'placeholder' => '910000000002'],
        ];

        foreach ($vendors as $i => $vendor) {
            $phone = $phones[$i] ?? null;

            if ($phone !== null) {
                Vendor::updateOrCreate(['name' => $vendor['name']], ['area' => $vendor['area'], 'phone' => $phone]);
            } else {
                Vendor::firstOrCreate(['name' => $vendor['name']], ['area' => $vendor['area'], 'phone' => $vendor['placeholder']]);
            }
        }
    }
}

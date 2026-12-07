<?php

namespace Database\Seeders;

use App\Models\Vendor;
use Illuminate\Database\Seeder;

/**
 * The demo grocery stores. With QUERY_DEMO_VENDOR_PHONES set, each number
 * gets its store (matched by number, so a rename doesn't duplicate it).
 * Without it, an empty table gets placeholder numbers nobody owns and a
 * filled one is left alone, so a deploy without the variable never undoes
 * stores set up elsewhere.
 */
class VendorSeeder extends Seeder
{
    /**
     * @var list<array{name: string, area: string, placeholder: string}>
     */
    private const array Stores = [
        ['name' => "Vivek's Store", 'area' => 'Azadpur Mandi, Delhi', 'placeholder' => '910000000001'],
        ['name' => 'Deepak Store', 'area' => 'Okhla, Delhi', 'placeholder' => '910000000002'],
    ];

    public function run(): void
    {
        $phones = config('vendor_queries.demo_vendor_phones');

        if ($phones === []) {
            if (Vendor::query()->doesntExist()) {
                foreach (self::Stores as $store) {
                    Vendor::create(['name' => $store['name'], 'area' => $store['area'], 'phone' => $store['placeholder']]);
                }
            }

            return;
        }

        foreach (self::Stores as $i => $store) {
            if (isset($phones[$i])) {
                Vendor::updateOrCreate(
                    ['phone' => $phones[$i]],
                    ['name' => $store['name'], 'area' => $store['area'], 'is_active' => true],
                );
            }
        }
    }
}

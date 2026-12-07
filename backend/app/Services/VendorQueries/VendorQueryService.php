<?php

namespace App\Services\VendorQueries;

use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorQuery;
use Illuminate\Support\Collection;
use Illuminate\Support\Str;
use RuntimeException;

/**
 * Sends a buyer's query to each chosen vendor on WhatsApp: one message and
 * one row per vendor. A vendor the message fails for is recorded as failed;
 * the others still go out.
 */
class VendorQueryService
{
    public function __construct(private QuerySender $sender) {}

    /**
     * @param  Collection<int, Vendor>  $vendors
     * @param  list<array{name: string, quantity: int, unit: ?string}>  $items
     * @return Collection<int, VendorQuery>
     */
    public function send(User $buyer, Collection $vendors, array $items, ?int $budget, ?string $message): Collection
    {
        $batch = (string) Str::uuid();
        $whatsapp = new QueryMessage(
            $this->text($buyer, $items, $budget, $message),
            $this->params($buyer, $items, $budget, $message),
        );

        return $vendors->map(function (Vendor $vendor) use ($batch, $buyer, $items, $budget, $message, $whatsapp): VendorQuery {
            try {
                $messageId = $this->sender->send($vendor->phone, $whatsapp);
                $status = VendorQuery::Sent;
            } catch (RuntimeException $e) {
                report($e);
                $messageId = null;
                $status = VendorQuery::Failed;
            }

            return VendorQuery::create([
                'batch' => $batch,
                'user_id' => $buyer->id,
                'vendor_id' => $vendor->id,
                'items' => $items,
                'budget' => $budget,
                'message' => $message,
                'status' => $status,
                'whatsapp_message_id' => $messageId,
            ])->setRelation('vendor', $vendor);
        })->values();
    }

    /**
     * The `vendor_query` template's body params: buyer, WhatsApp, items,
     * budget, note. WhatsApp refuses params that are empty or hold line
     * breaks, tabs or long runs of spaces, so each is one tidy line.
     *
     * @param  list<array{name: string, quantity: int, unit: ?string}>  $items
     * @return array{0: string, 1: string, 2: string, 3: string, 4: string}
     */
    public function params(User $buyer, array $items, ?int $budget, ?string $message): array
    {
        $line = fn (?string $value, int $limit, string $fallback): string => Str::limit(
            trim((string) preg_replace('/\s+/u', ' ', (string) $value)),
            $limit,
        ) ?: $fallback;

        $list = implode(', ', array_map(
            fn (array $item): string => $item['name'].' '.$item['quantity'].(filled($item['unit'] ?? null) ? ' x '.$item['unit'] : ''),
            $items,
        ));

        return [
            $line($buyer->name, 60, 'An Erizo buyer'),
            $buyer->phone === null ? 'Not given' : '+'.$buyer->phone,
            $line($list, 600, 'Not given'),
            $budget === null ? 'Not given' : '₹'.number_format($budget),
            $line($message, 200, 'None'),
        ];
    }

    /**
     * What the vendor reads, with a link to answer the buyer on WhatsApp.
     *
     * @param  list<array{name: string, quantity: int, unit: ?string}>  $items
     */
    public function text(User $buyer, array $items, ?int $budget, ?string $message): string
    {
        $lines = ['🛒 *New grocery query from Erizo*', ''];
        $lines[] = 'Buyer: *'.$buyer->name.'*';

        if ($buyer->phone !== null) {
            $lines[] = 'WhatsApp: +'.$buyer->phone;
        }

        $lines[] = '';

        foreach ($items as $item) {
            $pack = filled($item['unit'] ?? null) ? ' × '.$item['unit'] : '';
            $lines[] = "• {$item['name']}: {$item['quantity']}{$pack}";
        }

        $lines[] = '';
        $lines[] = 'Budget: '.($budget === null ? 'Not given' : '₹'.number_format($budget));

        if (filled($message)) {
            $lines[] = 'Note: '.Str::limit($message, 300);
        }

        if ($buyer->phone !== null) {
            $lines[] = '';
            $lines[] = 'Reply to the buyer: https://wa.me/'.$buyer->phone;
        }

        return implode("\n", $lines);
    }
}

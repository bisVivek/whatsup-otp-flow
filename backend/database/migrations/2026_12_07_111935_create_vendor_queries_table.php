<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * One row per vendor a query went to. A bulk query to two vendors is two
     * rows sharing a batch.
     */
    public function up(): void
    {
        Schema::create('vendor_queries', function (Blueprint $table) {
            $table->id();
            $table->uuid('batch')->index();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('vendor_id')->constrained()->cascadeOnDelete();
            // [{name, quantity, unit}]
            $table->json('items');
            $table->unsignedInteger('budget')->nullable();
            $table->text('message')->nullable();
            // sent: WhatsApp took it; failed: it didn't.
            $table->string('status', 10);
            $table->string('whatsapp_message_id')->nullable();
            $table->timestamps();

            $table->index(['user_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('vendor_queries');
    }
};

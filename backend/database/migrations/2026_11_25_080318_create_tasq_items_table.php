<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('tasq_items', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('tasq_id')->constrained('tasqs')->cascadeOnDelete();
            $table->integer('row_no');
            $table->text('description');
            $table->boolean('is_completed')->default(false);
            $table->timestamps();
            $table->timestamp('synced_at')->nullable();
            $table->timestamp('deleted_at')->nullable();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('tasq_items');
    }
};

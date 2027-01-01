<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('game_saves', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('game_key', 100);
            $table->foreignUuid('user_id')->nullable()->constrained('users')->cascadeOnDelete();
            $table->longText('state_json');
            $table->integer('score')->default(0);
            $table->integer('high_score')->default(0);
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
        Schema::dropIfExists('game_saves');
    }
};

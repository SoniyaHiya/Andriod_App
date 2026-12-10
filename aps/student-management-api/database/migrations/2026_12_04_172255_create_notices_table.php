<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('notices', function (Blueprint $table) {
            $table->id();

            // Connect notice with a group.
            $table->foreignId('group_id')
                ->constrained('groups')
                ->cascadeOnDelete();

            // Notice information.
            $table->string('title');
            $table->text('description');
            $table->date('date');

            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('notices');
    }
};
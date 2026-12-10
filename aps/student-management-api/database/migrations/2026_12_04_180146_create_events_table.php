<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('events', function (Blueprint $table) {
            $table->id();

            // Connect event with a group.
            $table->foreignId('group_id')
                ->constrained('groups')
                ->cascadeOnDelete();

            // Event information.
            $table->string('title');
            $table->text('description');
            $table->date('date');
            $table->time('time');
            $table->string('venue');

            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('events');
    }
};
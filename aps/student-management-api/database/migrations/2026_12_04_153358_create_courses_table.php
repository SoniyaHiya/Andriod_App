<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('courses', function (Blueprint $table) {
            $table->id();

            // Connect each course with its group.
            $table->foreignId('group_id')
                ->constrained('groups')
                ->cascadeOnDelete();

            // Course information.
            $table->string('code');
            $table->string('name');
            $table->decimal('credit', 4, 1);
            $table->string('instructor');

            // Prevent duplicate course codes within the same group.
            $table->unique(['group_id', 'code']);

            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('courses');
    }
};
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('assignments', function (Blueprint $table) {
            $table->id();

            // Connect assignment with a group.
            $table->foreignId('group_id')
                ->constrained('groups')
                ->cascadeOnDelete();

            // Connect assignment with a course.
            $table->foreignId('course_id')
                ->constrained('courses')
                ->cascadeOnDelete();

            // Assignment information.
            $table->string('title');
            $table->text('description');
            $table->dateTime('deadline')->nullable();
            $table->string('attachment')->nullable();

            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('assignments');
    }
};
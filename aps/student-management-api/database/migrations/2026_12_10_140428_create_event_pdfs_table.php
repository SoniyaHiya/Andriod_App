<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('event_pdfs', function (Blueprint $table) {
            $table->id();

            $table->foreignId('group_id')
                ->constrained()
                ->cascadeOnDelete();

            $table->string('file_name');
            $table->string('pdf_path');

            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('event_pdfs');
    }
};
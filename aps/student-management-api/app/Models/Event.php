<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Event extends Model
{
    protected $fillable = [
        'group_id',
        'title',
        'description',
        'date',
        'time',
        'venue',
        'pdf_path',
    ];

    protected $appends = ['pdf_url'];

    // PDF URL.
    public function getPdfUrlAttribute()
    {
        return $this->pdf_path
            ? asset('storage/' . $this->pdf_path)
            : null;
    }

    // Each event belongs to one group.
    public function group(): BelongsTo
    {
        return $this->belongsTo(Group::class);
    }
}

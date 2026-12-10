<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Notice extends Model
{
    protected $fillable = [
        'group_id',
        'title',
        'description',
        'date',
        'pdf_path',
    ];

    protected $appends = [
        'pdf_url',
    ];

    public function getPdfUrlAttribute()
    {
        return $this->pdf_path
            ? asset('storage/' . $this->pdf_path)
            : null;
    }

    public function group(): BelongsTo
    {
        return $this->belongsTo(Group::class);
    }
}

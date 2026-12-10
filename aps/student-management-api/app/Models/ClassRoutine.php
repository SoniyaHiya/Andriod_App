<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ClassRoutine extends Model
{
    protected $fillable = [
        'group_id',
        'course_code',
        'course_name',
        'day',
        'start_time',
        'end_time',
        'room',
        'instructor',
        'pdf_path',
    ];

    protected $appends = ['pdf_url'];

    public function group(): BelongsTo
    {
        return $this->belongsTo(Group::class);
    }

    public function getPdfUrlAttribute()
    {
        return $this->pdf_path
            ? asset('storage/' . $this->pdf_path)
            : null;
    }
}

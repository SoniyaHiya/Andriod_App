<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ExamSchedule extends Model
{
    protected $fillable = [
        'group_id',
        'exam_name',
        'date',
        'time',
        'room',
        'details',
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

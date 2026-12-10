<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Assignment extends Model
{
    protected $fillable = [
        'group_id',
        'course_id',
        'title',
        'description',
        'deadline',
        'attachment',
        'pdf_path',
    ];

    protected $appends = ['pdf_url'];

    public function group()
    {
        return $this->belongsTo(Group::class);
    }

    public function course()
    {
        return $this->belongsTo(Course::class);
    }

    public function getPdfUrlAttribute()
    {
        return $this->pdf_path
            ? asset('storage/' . $this->pdf_path)
            : null;
    }
}

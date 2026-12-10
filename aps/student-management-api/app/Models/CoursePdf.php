<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CoursePdf extends Model
{
    use HasFactory;

    protected $fillable = [
        'group_id',
        'file_name',
        'pdf_path',
    ];

    public function group()
    {
        return $this->belongsTo(Group::class);
    }
}
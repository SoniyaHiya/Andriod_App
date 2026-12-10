<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ClassRoutinePdf extends Model
{
    protected $fillable = [
        'group_id',
        'file_name',
        'pdf_path',
    ];

    public function group(): BelongsTo
    {
        return $this->belongsTo(Group::class);
    }
}

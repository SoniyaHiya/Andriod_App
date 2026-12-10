<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Course extends Model
{
    protected $fillable = [
        'group_id',
        'code',
        'name',
        'credit',
        'instructor',
    ];

    // Each course belongs to one group.
    public function group(): BelongsTo
    {
        return $this->belongsTo(Group::class);
    }

    // A course can have multiple assignments.
    public function assignments(): HasMany
    {
        return $this->hasMany(Assignment::class);
    }
}
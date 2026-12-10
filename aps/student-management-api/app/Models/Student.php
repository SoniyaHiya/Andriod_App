<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Laravel\Sanctum\HasApiTokens;

class Student extends Model
{
    use HasApiTokens;

    protected $fillable = [
        'name',
        'phone',
        'department',
        'session',
        'registration_number',
        'password',
    ];

    protected $hidden = [
        'password',
    ];

    public function groups(): BelongsToMany
    {
        return $this->belongsToMany(
            Group::class,
            'group_user',
            'student_id',
            'group_id'
        )->withTimestamps();
    }
}
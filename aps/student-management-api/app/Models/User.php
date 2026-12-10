<?php

namespace App\Models;

use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

#[Fillable(['name', 'password'])]
#[Hidden(['password', 'remember_token'])]
class User extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable;

    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
        ];
    }

    // Groups created by this admin.
    public function groups(): HasMany
    {
        return $this->hasMany(Group::class, 'admin_id');
    }

    // Groups where this user is a promoted admin.
    public function promotedGroups(): BelongsToMany
    {
        return $this->belongsToMany(
            Group::class,
            'group_admins',
            'user_id',
            'group_id'
        )->withPivot('promoted_by')->withTimestamps();
    }
}
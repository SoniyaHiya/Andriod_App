<?php

namespace App\Models;

use App\Models\ExamSchedulePdf;
use App\Models\CoursePdf;
use App\Models\ClassRoutinePdf;
use App\Models\AssignmentPdf;
use App\Models\NoticePdf;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Group extends Model
{
    protected $fillable = [
        'name',
        'department',
        'session',
        'year',
        'semester',
        'join_code',
        'admin_id',
    ];

    // Original group owner.
    public function admin(): BelongsTo
    {
        return $this->belongsTo(User::class, 'admin_id');
    }

    // Admins promoted for this specific group.
    public function promotedAdmins(): BelongsToMany
    {
        return $this->belongsToMany(
            User::class,
            'group_admins',
            'group_id',
            'user_id'
        )->withPivot('promoted_by')->withTimestamps();
    }

    // Check whether a user can manage this group.
    public function isManagedBy(User $user): bool
    {
        if ($this->admin_id == $user->id) {
            return true;
        }

        return $this->promotedAdmins()
            ->where('users.id', $user->id)
            ->exists();
    }

    // Group students.
    public function students(): BelongsToMany
    {
        return $this->belongsToMany(
            Student::class,
            'group_user',
            'group_id',
            'student_id'
        )->withTimestamps();
    }

    public function courses(): HasMany
    {
        return $this->hasMany(Course::class);
    }

    public function classRoutines(): HasMany
    {
        return $this->hasMany(ClassRoutine::class);
    }

    public function assignments(): HasMany
    {
        return $this->hasMany(Assignment::class);
    }

    public function notices(): HasMany
    {
        return $this->hasMany(Notice::class);
    }

    public function examSchedules(): HasMany
    {
        return $this->hasMany(ExamSchedule::class);
    }

    public function events(): HasMany
    {
        return $this->hasMany(Event::class);
    }

    // Standalone Course PDFs.
    public function coursePdfs(): HasMany
    {
        return $this->hasMany(CoursePdf::class);
    }

    // Standalone Class Schedule PDFs.
    public function classRoutinePdfs(): HasMany
    {
        return $this->hasMany(ClassRoutinePdf::class);
    }

    // Standalone Assignment PDFs.
    public function assignmentPdfs(): HasMany
    {
        return $this->hasMany(AssignmentPdf::class);
    }

    // Standalone Exam Schedule PDFs.
    public function examSchedulePdfs(): HasMany
    {
        return $this->hasMany(ExamSchedulePdf::class);
    }

    // Standalone Notice PDFs.
    public function noticePdfs(): HasMany
    {
        return $this->hasMany(NoticePdf::class);
    }
}
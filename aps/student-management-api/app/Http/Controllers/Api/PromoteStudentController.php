<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Group;
use App\Models\Student;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class PromoteStudentController extends Controller
{
    // Show members of a specific group.
    public function members(Request $request, $groupId)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admins can view group members.',
            ], 403);
        }

        $group = Group::find($groupId);

        if (!$group) {
            return response()->json([
                'message' => 'Group not found.',
            ], 404);
        }

        if (!$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this group.',
            ], 403);
        }

        $students = $group->students()
            ->select(
                'students.id',
                'students.name',
                'students.registration_number',
                'students.department',
                'students.session',
                'students.admin_user_id'
            )
            ->orderBy('students.name')
            ->get();

        foreach ($students as $student) {
            $student->is_group_admin = false;

            if ($student->admin_user_id !== null) {
                $student->is_group_admin = $group->promotedAdmins()
                    ->where('users.id', $student->admin_user_id)
                    ->exists();
            }

            $student->makeHidden('admin_user_id');
        }

        return response()->json([
            'message' => 'Group members retrieved successfully.',
            'members' => $students,
        ], 200);
    }

    // Promote a student in a specific group.
    public function promote(Request $request, $groupId)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admins can promote students.',
            ], 403);
        }

        $group = Group::find($groupId);

        if (!$group) {
            return response()->json([
                'message' => 'Group not found.',
            ], 404);
        }

        if (!$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this group.',
            ], 403);
        }

        $request->validate([
            'registration_number' => 'required|string|max:50',
        ]);

        $student = Student::where(
            'registration_number',
            $request->registration_number
        )->first();

        if (!$student) {
            return response()->json([
                'message' => 'Student not found.',
            ], 404);
        }

        // Student must belong to this group.
        $isMember = $group->students()
            ->where('students.id', $student->id)
            ->exists();

        if (!$isMember) {
            return response()->json([
                'message' => 'This student is not a member of this group.',
            ], 422);
        }

        // Check whether already promoted in this group.
        $alreadyPromoted = $group->promotedAdmins()
            ->where('users.id', $student->admin_user_id)
            ->exists();

        if ($alreadyPromoted) {
            return response()->json([
                'message' => 'This student is already an admin in this group.',
            ], 422);
        }

        if (!$student->password) {
            return response()->json([
                'message' => 'Student password not found.',
            ], 422);
        }

        $newAdmin = DB::transaction(function () use ($student, $group, $admin) {

            // Reuse existing admin account if the student was promoted before.
            if ($student->admin_user_id !== null) {
                $user = User::find($student->admin_user_id);

                if (!$user) {
                    throw new \RuntimeException(
                        'Linked admin account not found.'
                    );
                }
            } else {
                // Create an admin account for this student.
                $user = new User();

                $user->name = $student->name;
                $user->password = $student->password;
                $user->is_admin = true;
                $user->save();

                $student->admin_user_id = $user->id;
                $student->save();
            }

            // Promote this user only in the selected group.
            $group->promotedAdmins()->attach($user->id, [
                'promoted_by' => $admin->id,
            ]);

            return $user;
        });

        $newAdmin->makeHidden(['password']);

        return response()->json([
            'message' => 'Student promoted to admin in this group successfully.',
            'admin' => $newAdmin,
        ], 200);
    }
}
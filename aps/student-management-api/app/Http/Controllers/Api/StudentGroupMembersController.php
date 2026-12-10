<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Group;
use App\Models\Student;
use Illuminate\Http\Request;

class StudentGroupMembersController extends Controller
{
    public function index($groupId, Request $request)
    {
        $student = $request->user();

        if (!($student instanceof Student)) {
            return response()->json([
                'message' => 'Only students can view group members.',
            ], 403);
        }

        $group = $student->groups()
            ->where('groups.id', $groupId)
            ->first();

        if (!$group) {
            return response()->json([
                'message' => 'You have not joined this group.',
            ], 403);
        }

        $members = $group->students()
            ->select(
                'students.id',
                'students.name',
                'students.registration_number',
                'students.department',
                'students.session'
            )
            ->get();

        return response()->json([
            'message' => 'Group members retrieved successfully.',
            'members' => $members,
        ], 200);
    }
}

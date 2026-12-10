<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Group;
use App\Models\Student;
use Illuminate\Http\Request;

class GroupJoinController extends Controller
{
    public function join(Request $request)
    {
        $request->validate([
            'group_name' => 'required|string',
            'join_code' => 'required|string',
        ]);

        $student = $request->user();

        if (!($student instanceof Student)) {
            return response()->json([
                'message' => 'Only students can join groups.',
            ], 403);
        }

        $groupName = trim($request->group_name);
        $joinCode = strtoupper(trim($request->join_code));

        $group = Group::whereRaw('LOWER(TRIM(name)) = ?', [
            strtolower($groupName),
        ])
            ->where('join_code', $joinCode)
            ->first();

        if (!$group) {
            return response()->json([
                'message' => 'Group Name or Join Code is incorrect.',
            ], 404);
        }

        if ($student->groups()->where('groups.id', $group->id)->exists()) {
            return response()->json([
                'message' => 'You have already joined this group.',
            ], 409);
        }

        $student->groups()->attach($group->id);

        return response()->json([
            'message' => 'Group joined successfully.',
            'group' => $group,
        ], 200);
    }

    public function leave($groupId, Request $request)
    {
        $student = $request->user();

        if (!($student instanceof Student)) {
            return response()->json([
                'message' => 'Only students can leave groups.',
            ], 403);
        }

        $group = $student->groups()
            ->where('groups.id', $groupId)
            ->first();

        if (!$group) {
            return response()->json([
                'message' => 'You have not joined this group.',
            ], 404);
        }

        $student->groups()->detach($group->id);

        return response()->json([
            'message' => 'You have left the group successfully.',
        ], 200);
    }
}

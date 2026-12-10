<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Group;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class AdminGroupController extends Controller
{
    // Update an existing group.
    public function update(Request $request, $id)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can update groups.',
            ], 403);
        }

        $group = Group::where('id', $id)
            ->where('admin_id', $admin->id)
            ->first();

        if (!$group) {
            return response()->json([
                'message' => 'Group not found.',
            ], 404);
        }

        $request->validate([
            'name' => 'required|string|max:255',
            'department' => 'nullable|string|max:255',
            'session' => 'nullable|string|max:255',
            'year' => 'nullable|string|max:50',
            'semester' => 'nullable|string|max:50',
            'join_code' => [
                'required',
                'string',
                'min:4',
                'max:20',
                'alpha_num',
                Rule::unique('groups', 'join_code')->ignore($group->id),
            ],
        ]);

        $group->update([
            'name' => $request->name,
            'department' => $request->department,
            'session' => $request->session,
            'year' => $request->year,
            'semester' => $request->semester,
            'join_code' => strtoupper($request->join_code),
        ]);

        return response()->json([
            'message' => 'Group updated successfully.',
            'group' => $group,
        ], 200);
    }

    // Delete an existing group.
    public function destroy(Request $request, $id)
    {
        $admin = $request->user();

        // Only admin can delete groups.
        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can delete groups.',
            ], 403);
        }

        // Find the group created by this admin.
        $group = Group::where('id', $id)
            ->where('admin_id', $admin->id)
            ->first();

        if (!$group) {
            return response()->json([
                'message' => 'Group not found.',
            ], 404);
        }

        // Delete the group.
        $group->delete();

        return response()->json([
            'message' => 'Group deleted successfully.',
        ], 200);
    }
}
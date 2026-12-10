<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Group;
use App\Models\User;
use Illuminate\Http\Request;

class GroupController extends Controller
{
    // Admin creates a new group.
    public function store(Request $request)
    {
        $admin = $request->user();

        // Only admin can create groups.
        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can create groups.',
            ], 403);
        }

        // Validate group information and custom join code.
        $request->validate([
            'name' => 'required|string|max:255',
            'department' => 'nullable|string|max:255',
            'session' => 'nullable|string|max:255',
            'year' => 'nullable|string|max:50',
            'semester' => 'nullable|string|max:50',
            'join_code' => 'required|string|min:4|max:20|alpha_num|unique:groups,join_code',
        ]);

        // Create group using admin-provided join code.
        $group = Group::create([
            'name' => $request->name,
            'department' => $request->department,
            'session' => $request->session,
            'year' => $request->year,
            'semester' => $request->semester,
            'join_code' => strtoupper($request->join_code),
            'admin_id' => $admin->id,
        ]);

        return response()->json([
            'message' => 'Group created successfully.',
            'group' => $group,
        ], 201);
    }
}
<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;

class AdminMyGroupsController extends Controller
{
    // Get all groups owned or managed by the logged-in admin.
    public function index(Request $request)
    {
        $admin = $request->user();

        // Only admin can view groups.
        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can view their groups.',
            ], 403);
        }

        // Get groups created by this admin.
        $ownedGroups = $admin->groups()
            ->get()
            ->map(function ($group) {
                $group->is_owner = true;
                return $group;
            });

        // Get groups where this admin was promoted.
        $promotedGroups = $admin->promotedGroups()
            ->get()
            ->map(function ($group) {
                $group->is_owner = false;
                return $group;
            });

        // Combine owned and promoted groups.
        $groups = $ownedGroups
            ->concat($promotedGroups)
            ->unique('id')
            ->values();

        return response()->json([
            'message' => 'Groups retrieved successfully.',
            'groups' => $groups,
        ], 200);
    }
}
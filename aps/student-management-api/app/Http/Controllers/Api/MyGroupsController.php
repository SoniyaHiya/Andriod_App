<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Student;
use Illuminate\Http\Request;

class MyGroupsController extends Controller
{
    public function index(Request $request)
    {
        $student = $request->user();

        if (!$student instanceof Student) {
            return response()->json([
                'message' => 'Only students can view their groups.',
            ], 403);
        }

        $groups = $student->groups()->get();

        return response()->json([
            'message' => 'Groups retrieved successfully.',
            'groups' => $groups,
        ], 200);
    }
}
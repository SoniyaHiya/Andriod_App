<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Course;
use App\Models\Group;
use App\Models\Student;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class CourseController extends Controller
{
    // Admin views all courses of a selected group.
    public function index(Request $request, $groupId)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can view courses.',
            ], 403);
        }

        $group = Group::find($groupId);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.',
            ], 404);
        }

        return response()->json([
            'message' => 'Courses retrieved successfully.',
            'courses' => $group->courses()->get(),
        ], 200);
    }

    // Student views courses of a group they have joined.
    public function studentIndex(Request $request, $groupId)
    {
        $student = $request->user();

        if (!($student instanceof Student)) {
            return response()->json([
                'message' => 'Only students can view courses.',
            ], 403);
        }

        $group = $student->groups()
            ->where('groups.id', $groupId)
            ->first();

        if (!$group) {
            return response()->json([
                'message' => 'Group not found or you have not joined this group.',
            ], 404);
        }

        return response()->json([
            'message' => 'Courses retrieved successfully.',
            'courses' => $group->courses()->get(),
        ], 200);
    }

    // Add a new course.
    public function store(Request $request)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can add courses.',
            ], 403);
        }

        $request->validate([
            'group_id' => 'required|integer|exists:groups,id',
            'code' => 'required|string|max:50',
            'name' => 'required|string|max:255',
            'credit' => 'required|numeric|min:0|max:99.9',
            'instructor' => 'required|string|max:255',
        ]);

        $group = Group::find($request->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.',
            ], 403);
        }

        $request->validate([
            'code' => [
                'required',
                'string',
                'max:50',
                Rule::unique('courses', 'code')
                    ->where('group_id', $group->id),
            ],
        ]);

        $course = Course::create([
            'group_id' => $group->id,
            'code' => strtoupper($request->code),
            'name' => $request->name,
            'credit' => $request->credit,
            'instructor' => $request->instructor,
        ]);

        return response()->json([
            'message' => 'Course added successfully.',
            'course' => $course,
        ], 201);
    }

    // Update an existing course.
    public function update(Request $request, $id)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can update courses.',
            ], 403);
        }

        $course = Course::find($id);

        if (!$course) {
            return response()->json([
                'message' => 'Course not found.',
            ], 404);
        }

        $group = Group::find($course->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this course.',
            ], 403);
        }

        $request->validate([
            'code' => [
                'required',
                'string',
                'max:50',
                Rule::unique('courses', 'code')
                    ->where('group_id', $course->group_id)
                    ->ignore($course->id),
            ],
            'name' => 'required|string|max:255',
            'credit' => 'required|numeric|min:0|max:99.9',
            'instructor' => 'required|string|max:255',
        ]);

        $course->update([
            'code' => strtoupper($request->code),
            'name' => $request->name,
            'credit' => $request->credit,
            'instructor' => $request->instructor,
        ]);

        return response()->json([
            'message' => 'Course updated successfully.',
            'course' => $course,
        ], 200);
    }

    // Delete a course.
    public function destroy(Request $request, $id)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can delete courses.',
            ], 403);
        }

        $course = Course::find($id);

        if (!$course) {
            return response()->json([
                'message' => 'Course not found.',
            ], 404);
        }

        $group = Group::find($course->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this course.',
            ], 403);
        }

        $course->delete();

        return response()->json([
            'message' => 'Course deleted successfully.',
        ], 200);
    }
}
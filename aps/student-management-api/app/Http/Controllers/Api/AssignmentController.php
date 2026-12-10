<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Assignment;
use App\Models\Course;
use App\Models\Group;
use App\Models\User;
use App\Models\Student;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class AssignmentController extends Controller
{
    // View all assignments of a managed group.
    public function index(Request $request, $groupId)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can view assignments.',
            ], 403);
        }

        $group = Group::find($groupId);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.',
            ], 404);
        }

        return response()->json([
            'message' => 'Assignments retrieved successfully.',
            'assignments' => $group->assignments()
                ->with('course')
                ->get(),
        ], 200);
    }

    // View assignments of a group joined by the student.
    public function studentIndex(Request $request, $groupId)
    {
        $student = $request->user();

        if (!($student instanceof Student)) {
            return response()->json([
                'message' => 'Only students can view assignments.',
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
            'message' => 'Assignments retrieved successfully.',
            'assignments' => $group->assignments()
                ->with('course')
                ->get(),
        ], 200);
    }

    // Add a new assignment with optional PDF.
    public function store(Request $request)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can add assignments.',
            ], 403);
        }

        $request->validate([
            'group_id' => 'required|integer|exists:groups,id',
            'course_id' => 'required|integer|exists:courses,id',
            'title' => 'required|string|max:255',
            'description' => 'required|string',
            'deadline' => 'nullable|date',
            'attachment' => 'nullable|string|max:255',
            'pdf' => 'nullable|file|mimes:pdf|max:10240',
        ]);

        $group = Group::find($request->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.',
            ], 403);
        }

        $course = Course::where('id', $request->course_id)
            ->where('group_id', $group->id)
            ->first();

        if (!$course) {
            return response()->json([
                'message' => 'Course not found in this group.',
            ], 404);
        }

        $pdfPath = null;

        if ($request->hasFile('pdf')) {
            $pdfPath = $request->file('pdf')
                ->store('assignments', 'public');
        }

        $assignment = Assignment::create([
            'group_id' => $group->id,
            'course_id' => $course->id,
            'title' => $request->title,
            'description' => $request->description,
            'deadline' => $request->deadline,
            'attachment' => $request->attachment,
            'pdf_path' => $pdfPath,
        ]);

        return response()->json([
            'message' => 'Assignment added successfully.',
            'assignment' => $assignment->load('course'),
        ], 201);
    }

    // Update an existing assignment and optionally replace its PDF.
    public function update(Request $request, $id)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can update assignments.',
            ], 403);
        }

        $assignment = Assignment::find($id);

        if (!$assignment) {
            return response()->json([
                'message' => 'Assignment not found.',
            ], 404);
        }

        $group = Group::find($assignment->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this assignment.',
            ], 403);
        }

        $request->validate([
            'course_id' => 'required|integer|exists:courses,id',
            'title' => 'required|string|max:255',
            'description' => 'required|string',
            'deadline' => 'nullable|date',
            'attachment' => 'nullable|string|max:255',
            'pdf' => 'nullable|file|mimes:pdf|max:10240',
        ]);

        $course = Course::where('id', $request->course_id)
            ->where('group_id', $assignment->group_id)
            ->first();

        if (!$course) {
            return response()->json([
                'message' => 'Course not found in this group.',
            ], 404);
        }

        // Replace the old PDF only when a new PDF is uploaded.
        if ($request->hasFile('pdf')) {
            if ($assignment->pdf_path) {
                Storage::disk('public')->delete($assignment->pdf_path);
            }

            $assignment->pdf_path = $request->file('pdf')
                ->store('assignments', 'public');
        }

        $assignment->update([
            'course_id' => $course->id,
            'title' => $request->title,
            'description' => $request->description,
            'deadline' => $request->deadline,
            'attachment' => $request->attachment,
            'pdf_path' => $assignment->pdf_path,
        ]);

        return response()->json([
            'message' => 'Assignment updated successfully.',
            'assignment' => $assignment->fresh()->load('course'),
        ], 200);
    }

    // Delete only the attached PDF.
    public function deletePdf(Request $request, $id)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can delete assignment PDF.',
            ], 403);
        }

        $assignment = Assignment::find($id);

        if (!$assignment) {
            return response()->json([
                'message' => 'Assignment not found.',
            ], 404);
        }

        $group = Group::find($assignment->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this assignment.',
            ], 403);
        }

        if ($assignment->pdf_path) {
            Storage::disk('public')->delete($assignment->pdf_path);

            $assignment->pdf_path = null;
            $assignment->save();
        }

        return response()->json([
            'message' => 'Assignment PDF deleted successfully.',
        ], 200);
    }

    // Download assignment PDF by an authorized student or group admin.
    public function downloadPdf(Request $request, $id)
    {
        $user = $request->user();

        $assignment = Assignment::find($id);

        if (!$assignment || !$assignment->pdf_path) {
            return response()->json([
                'message' => 'Assignment PDF not found.',
            ], 404);
        }

        $group = Group::find($assignment->group_id);

        if (!$group) {
            return response()->json([
                'message' => 'Group not found.',
            ], 404);
        }

        if ($user instanceof Student) {
            $isMember = $user->groups()
                ->where('groups.id', $group->id)
                ->exists();

            if (!$isMember) {
                return response()->json([
                    'message' => 'You are not a member of this group.',
                ], 403);
            }
        } elseif ($user instanceof User && $user->is_admin) {
            if (!$group->isManagedBy($user)) {
                return response()->json([
                    'message' => 'You cannot access this assignment.',
                ], 403);
            }
        } else {
            return response()->json([
                'message' => 'Unauthorized.',
            ], 403);
        }

        if (!Storage::disk('public')->exists($assignment->pdf_path)) {
            return response()->json([
                'message' => 'PDF file does not exist.',
            ], 404);
        }

        return Storage::disk('public')->download(
            $assignment->pdf_path,
            basename($assignment->pdf_path)
        );
    }

    // Delete an assignment and its attached PDF.
    public function destroy(Request $request, $id)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can delete assignments.',
            ], 403);
        }

        $assignment = Assignment::find($id);

        if (!$assignment) {
            return response()->json([
                'message' => 'Assignment not found.',
            ], 404);
        }

        $group = Group::find($assignment->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this assignment.',
            ], 403);
        }

        if ($assignment->pdf_path) {
            Storage::disk('public')->delete($assignment->pdf_path);
        }

        $assignment->delete();

        return response()->json([
            'message' => 'Assignment deleted successfully.',
        ], 200);
    }
}

<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\ClassRoutine;
use App\Models\Group;
use App\Models\User;
use App\Models\Student;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class ClassRoutineController extends Controller
{
    // View all class routines of a managed group.
    public function index(Request $request, $groupId)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can view class routines.',
            ], 403);
        }

        $group = Group::find($groupId);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.',
            ], 404);
        }

        return response()->json([
            'message' => 'Class routines retrieved successfully.',
            'class_routines' => $group->classRoutines()->get(),
        ], 200);
    }

    // View class routines of a group joined by the student.
    public function studentIndex(Request $request, $groupId)
    {
        $student = $request->user();

        if (!($student instanceof Student)) {
            return response()->json([
                'message' => 'Only students can view class schedules.',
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
            'message' => 'Class schedules retrieved successfully.',
            'class_routines' => $group->classRoutines()->get(),
        ], 200);
    }

    // Add a new class routine.
    public function store(Request $request)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can add class routines.',
            ], 403);
        }

        $request->validate([
            'group_id' => 'required|integer|exists:groups,id',
            'course_code' => 'required|string|max:50',
            'course_name' => 'required|string|max:255',
            'day' => 'required|in:Saturday,Sunday,Monday,Tuesday,Wednesday,Thursday,Friday',
            'start_time' => 'required|date_format:H:i',
            'end_time' => 'required|date_format:H:i|after:start_time',
            'room' => 'nullable|string|max:100',
            'instructor' => 'nullable|string|max:255',
            'pdf' => 'nullable|file|mimes:pdf|max:10240',
        ]);

        $group = Group::find($request->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.',
            ], 403);
        }

        $pdfPath = null;

        if ($request->hasFile('pdf')) {
            $pdfPath = $request->file('pdf')->store(
                'class_routines',
                'public'
            );
        }

        $routine = ClassRoutine::create([
            'group_id' => $group->id,
            'course_code' => strtoupper($request->course_code),
            'course_name' => $request->course_name,
            'day' => $request->day,
            'start_time' => $request->start_time,
            'end_time' => $request->end_time,
            'room' => $request->room,
            'instructor' => $request->instructor,
            'pdf_path' => $pdfPath,
        ]);

        return response()->json([
            'message' => 'Class routine added successfully.',
            'class_routine' => $routine,
        ], 201);
    }

    // Update an existing class routine.
    public function update(Request $request, $id)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can update class routines.',
            ], 403);
        }

        $routine = ClassRoutine::find($id);

        if (!$routine) {
            return response()->json([
                'message' => 'Class routine not found.',
            ], 404);
        }

        $group = Group::find($routine->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this class routine.',
            ], 403);
        }

        $request->validate([
            'course_code' => 'required|string|max:50',
            'course_name' => 'required|string|max:255',
            'day' => 'required|in:Saturday,Sunday,Monday,Tuesday,Wednesday,Thursday,Friday',
            'start_time' => 'required|date_format:H:i',
            'end_time' => 'required|date_format:H:i|after:start_time',
            'room' => 'nullable|string|max:100',
            'instructor' => 'nullable|string|max:255',
            'pdf' => 'nullable|file|mimes:pdf|max:10240',
        ]);

        $routine->course_code = strtoupper($request->course_code);
        $routine->course_name = $request->course_name;
        $routine->day = $request->day;
        $routine->start_time = $request->start_time;
        $routine->end_time = $request->end_time;
        $routine->room = $request->room;
        $routine->instructor = $request->instructor;

        // Replace old PDF if a new PDF is uploaded.
        if ($request->hasFile('pdf')) {
            if ($routine->pdf_path) {
                Storage::disk('public')->delete($routine->pdf_path);
            }

            $routine->pdf_path = $request->file('pdf')->store(
                'class_routines',
                'public'
            );
        }

        $routine->save();

        return response()->json([
            'message' => 'Class routine updated successfully.',
            'class_routine' => $routine,
        ], 200);
    }

    // Delete only the attached PDF.
    public function deletePdf(Request $request, $id)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can delete the PDF.',
            ], 403);
        }

        $routine = ClassRoutine::find($id);

        if (!$routine) {
            return response()->json([
                'message' => 'Class routine not found.',
            ], 404);
        }

        $group = Group::find($routine->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this class routine.',
            ], 403);
        }

        if ($routine->pdf_path) {
            Storage::disk('public')->delete($routine->pdf_path);
            $routine->pdf_path = null;
            $routine->save();
        }

        return response()->json([
            'message' => 'PDF deleted successfully.',
        ], 200);
    }

    // Download PDF for an authorized student or group admin.
    public function downloadPdf(Request $request, $id)
    {
        $user = $request->user();

        $routine = ClassRoutine::find($id);

        if (!$routine) {
            return response()->json([
                'message' => 'Class routine not found.',
            ], 404);
        }

        $group = Group::find($routine->group_id);

        if (!$group) {
            return response()->json([
                'message' => 'Group not found.',
            ], 404);
        }

        $authorized = false;

        if ($user instanceof Student) {
            $authorized = $user->groups()
                ->where('groups.id', $group->id)
                ->exists();
        } elseif ($user instanceof User && $user->is_admin) {
            $authorized = $group->isManagedBy($user);
        }

        if (!$authorized) {
            return response()->json([
                'message' => 'You are not allowed to download this PDF.',
            ], 403);
        }

        if (!$routine->pdf_path ||
            !Storage::disk('public')->exists($routine->pdf_path)) {
            return response()->json([
                'message' => 'PDF file not found.',
            ], 404);
        }

        $filename = 'class_schedule_' . $routine->id . '.pdf';

        return Storage::disk('public')->download(
            $routine->pdf_path,
            $filename
        );
    }

    // Delete a class routine and its attached PDF.
    public function destroy(Request $request, $id)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can delete class routines.',
            ], 403);
        }

        $routine = ClassRoutine::find($id);

        if (!$routine) {
            return response()->json([
                'message' => 'Class routine not found.',
            ], 404);
        }

        $group = Group::find($routine->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this class routine.',
            ], 403);
        }

        if ($routine->pdf_path) {
            Storage::disk('public')->delete($routine->pdf_path);
        }

        $routine->delete();

        return response()->json([
            'message' => 'Class routine deleted successfully.',
        ], 200);
    }
}

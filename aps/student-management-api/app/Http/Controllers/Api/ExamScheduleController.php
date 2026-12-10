<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\ExamSchedule;
use App\Models\Group;
use App\Models\Student;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class ExamScheduleController extends Controller
{
    // Show all exam schedules of a managed group.
    public function index(Request $request, $groupId)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json(['message' => 'Unauthorized access.'], 403);
        }

        $group = Group::find($groupId);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.'
            ], 404);
        }

        return response()->json([
            'message' => 'Exam schedules retrieved successfully.',
            'exam_schedules' => $group->examSchedules()->orderBy('date')->get()
        ], 200);
    }

    // Student exam schedules.
    public function studentIndex(Request $request, $groupId)
    {
        $student = $request->user();

        if (!$student instanceof Student) {
            return response()->json([
                'message' => 'Only students can view exam schedules.'
            ], 403);
        }

        $group = $student->groups()
            ->where('groups.id', $groupId)
            ->first();

        if (!$group) {
            return response()->json([
                'message' => 'Group not found or you have not joined this group.'
            ], 404);
        }

        return response()->json([
            'message' => 'Exam schedules retrieved successfully.',
            'exam_schedules' => $group->examSchedules()->orderBy('date')->get()
        ], 200);
    }

    // Create exam schedule.
    public function store(Request $request)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json(['message' => 'Unauthorized access.'], 403);
        }

        $validated = $request->validate([
            'group_id' => 'required|exists:groups,id',
            'exam_name' => 'required|string|max:255',
            'date' => 'required|date',
            'time' => 'required|date_format:H:i',
            'room' => 'required|string|max:255',
            'details' => 'nullable|string',
            'pdf' => 'nullable|file|mimes:pdf|max:10240',
        ]);

        $group = Group::find($validated['group_id']);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.'
            ], 403);
        }

        $pdfPath = null;

        if ($request->hasFile('pdf')) {
            $pdfPath = $request->file('pdf')->store('exam_schedules', 'public');
        }

        $examSchedule = $group->examSchedules()->create([
            'exam_name' => $validated['exam_name'],
            'date' => $validated['date'],
            'time' => $validated['time'],
            'room' => $validated['room'],
            'details' => $validated['details'] ?? null,
            'pdf_path' => $pdfPath,
        ]);

        return response()->json([
            'message' => 'Exam schedule created successfully.',
            'exam_schedule' => $examSchedule
        ], 201);
    }

    // Update exam schedule.
    public function update(Request $request, $id)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json(['message' => 'Unauthorized access.'], 403);
        }

        $examSchedule = ExamSchedule::find($id);

        if (!$examSchedule) {
            return response()->json(['message' => 'Exam schedule not found.'], 404);
        }

        $group = Group::find($examSchedule->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this exam schedule.'
            ], 403);
        }

        $validated = $request->validate([
            'exam_name' => 'required|string|max:255',
            'date' => 'required|date',
            'time' => 'required|date_format:H:i',
            'room' => 'required|string|max:255',
            'details' => 'nullable|string',
            'pdf' => 'nullable|file|mimes:pdf|max:10240',
        ]);

        if ($request->hasFile('pdf')) {
            if ($examSchedule->pdf_path) {
                Storage::disk('public')->delete($examSchedule->pdf_path);
            }

            $validated['pdf_path'] = $request->file('pdf')
                ->store('exam_schedules', 'public');
        }

        unset($validated['pdf']);

        $examSchedule->update($validated);

        return response()->json([
            'message' => 'Exam schedule updated successfully.',
            'exam_schedule' => $examSchedule->fresh()
        ], 200);
    }

    // Delete only attached PDF.
    public function deletePdf(Request $request, $id)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json(['message' => 'Unauthorized access.'], 403);
        }

        $examSchedule = ExamSchedule::find($id);

        if (!$examSchedule) {
            return response()->json(['message' => 'Exam schedule not found.'], 404);
        }

        $group = Group::find($examSchedule->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this exam schedule.'
            ], 403);
        }

        if ($examSchedule->pdf_path) {
            Storage::disk('public')->delete($examSchedule->pdf_path);
            $examSchedule->pdf_path = null;
            $examSchedule->save();
        }

        return response()->json([
            'message' => 'PDF deleted successfully.'
        ], 200);
    }

    // Download PDF for authorized student or admin.
    public function downloadPdf(Request $request, $id)
    {
        $examSchedule = ExamSchedule::find($id);

        if (!$examSchedule || !$examSchedule->pdf_path) {
            return response()->json(['message' => 'PDF not found.'], 404);
        }

        $group = Group::find($examSchedule->group_id);
        $user = $request->user();

        if (!$group || !$user) {
            return response()->json(['message' => 'Unauthorized access.'], 403);
        }

        if ($user instanceof Student) {
            $membership = $user->groups()
                ->where('groups.id', $group->id)
                ->exists();

            if (!$membership) {
                return response()->json(['message' => 'Unauthorized access.'], 403);
            }
        } elseif ($user instanceof User && $user->is_admin) {
            if (!$group->isManagedBy($user)) {
                return response()->json(['message' => 'Unauthorized access.'], 403);
            }
        } else {
            return response()->json(['message' => 'Unauthorized access.'], 403);
        }

        if (!Storage::disk('public')->exists($examSchedule->pdf_path)) {
            return response()->json(['message' => 'PDF file not found.'], 404);
        }

        return Storage::disk('public')->download($examSchedule->pdf_path);
    }

    // Delete complete exam schedule and its PDF.
    public function destroy(Request $request, $id)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json(['message' => 'Unauthorized access.'], 403);
        }

        $examSchedule = ExamSchedule::find($id);

        if (!$examSchedule) {
            return response()->json(['message' => 'Exam schedule not found.'], 404);
        }

        $group = Group::find($examSchedule->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this exam schedule.'
            ], 403);
        }

        if ($examSchedule->pdf_path) {
            Storage::disk('public')->delete($examSchedule->pdf_path);
        }

        $examSchedule->delete();

        return response()->json([
            'message' => 'Exam schedule deleted successfully.'
        ], 200);
    }
}

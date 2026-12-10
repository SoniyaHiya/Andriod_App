<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\ExamSchedulePdf;
use App\Models\Group;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class ExamSchedulePdfController extends Controller
{
    // Admin: View Exam Schedule PDF Library.
    public function index(Request $request, $groupId)
    {
        $user = $request->user();

        $group = Group::findOrFail($groupId);

        if (!$group->isManagedBy($user)) {
            return response()->json([
                'message' => 'Unauthorized access.',
            ], 403);
        }

        return response()->json([
            'exam_schedule_pdfs' => $group->examSchedulePdfs()
                ->latest()
                ->get(),
        ]);
    }

    // Student: View Exam Schedule PDF Library.
    public function studentIndex(Request $request, $groupId)
    {
        $student = $request->user();

        $group = Group::findOrFail($groupId);

        $isMember = $group->students()
            ->where('students.id', $student->id)
            ->exists();

        if (!$isMember) {
            return response()->json([
                'message' => 'You are not a member of this group.',
            ], 403);
        }

        return response()->json([
            'exam_schedule_pdfs' => $group->examSchedulePdfs()
                ->latest()
                ->get(),
        ]);
    }

    // Admin: Upload a new Exam Schedule PDF.
    public function store(Request $request, $groupId)
    {
        $user = $request->user();

        $group = Group::findOrFail($groupId);

        if (!$group->isManagedBy($user)) {
            return response()->json([
                'message' => 'Unauthorized access.',
            ], 403);
        }

        $request->validate([
            'pdf' => 'required|file|mimes:pdf|max:10240',
        ]);

        $file = $request->file('pdf');

        $path = $file->store('exam_schedule_pdfs', 'public');

        $pdf = ExamSchedulePdf::create([
            'group_id' => $group->id,
            'file_name' => $file->getClientOriginalName(),
            'pdf_path' => $path,
        ]);

        return response()->json([
            'message' => 'Exam Schedule PDF uploaded successfully.',
            'exam_schedule_pdf' => $pdf,
        ], 201);
    }

    // Admin: Replace an existing Exam Schedule PDF.
    public function replacePdf(Request $request, $id)
    {
        $pdf = ExamSchedulePdf::findOrFail($id);

        $group = $pdf->group;

        if (!$group->isManagedBy($request->user())) {
            return response()->json([
                'message' => 'Unauthorized access.',
            ], 403);
        }

        $request->validate([
            'pdf' => 'required|file|mimes:pdf|max:10240',
        ]);

        $file = $request->file('pdf');

        if ($pdf->pdf_path) {
            Storage::disk('public')->delete($pdf->pdf_path);
        }

        $path = $file->store('exam_schedule_pdfs', 'public');

        $pdf->update([
            'file_name' => $file->getClientOriginalName(),
            'pdf_path' => $path,
        ]);

        return response()->json([
            'message' => 'Exam Schedule PDF replaced successfully.',
            'exam_schedule_pdf' => $pdf,
        ]);
    }

    // Admin or group member: Download Exam Schedule PDF.
    public function downloadPdf(Request $request, $id)
    {
        $pdf = ExamSchedulePdf::findOrFail($id);

        $group = $pdf->group;

        $user = $request->user();

        $isAdmin = $group->isManagedBy($user);

        $isStudent = $group->students()
            ->where('students.id', $user->id)
            ->exists();

        if (!$isAdmin && !$isStudent) {
            return response()->json([
                'message' => 'Unauthorized access.',
            ], 403);
        }

        if (!Storage::disk('public')->exists($pdf->pdf_path)) {
            return response()->json([
                'message' => 'PDF file not found.',
            ], 404);
        }

        return Storage::disk('public')->download(
            $pdf->pdf_path,
            $pdf->file_name
        );
    }

    // Admin: Delete an Exam Schedule PDF.
    public function destroy(Request $request, $id)
    {
        $pdf = ExamSchedulePdf::findOrFail($id);

        $group = $pdf->group;

        if (!$group->isManagedBy($request->user())) {
            return response()->json([
                'message' => 'Unauthorized access.',
            ], 403);
        }

        if ($pdf->pdf_path) {
            Storage::disk('public')->delete($pdf->pdf_path);
        }

        $pdf->delete();

        return response()->json([
            'message' => 'Exam Schedule PDF deleted successfully.',
        ]);
    }
}
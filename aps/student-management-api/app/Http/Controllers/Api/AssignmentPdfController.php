<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AssignmentPdf;
use App\Models\Group;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class AssignmentPdfController extends Controller
{
    // Admin: View Assignment PDF Library.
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
            'assignment_pdfs' => $group->assignmentPdfs()
                ->latest()
                ->get(),
        ]);
    }

    // Student: View Assignment PDF Library.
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
            'assignment_pdfs' => $group->assignmentPdfs()
                ->latest()
                ->get(),
        ]);
    }

    // Admin: Upload a new Assignment PDF.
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

        $path = $file->store('assignment_pdfs', 'public');

        $pdf = AssignmentPdf::create([
            'group_id' => $group->id,
            'file_name' => $file->getClientOriginalName(),
            'pdf_path' => $path,
        ]);

        return response()->json([
            'message' => 'Assignment PDF uploaded successfully.',
            'assignment_pdf' => $pdf,
        ], 201);
    }

    // Admin: Replace an existing Assignment PDF.
    public function replacePdf(Request $request, $id)
    {
        $pdf = AssignmentPdf::findOrFail($id);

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

        $path = $file->store('assignment_pdfs', 'public');

        $pdf->update([
            'file_name' => $file->getClientOriginalName(),
            'pdf_path' => $path,
        ]);

        return response()->json([
            'message' => 'Assignment PDF replaced successfully.',
            'assignment_pdf' => $pdf,
        ]);
    }

    // Admin or group member: Download Assignment PDF.
    public function downloadPdf(Request $request, $id)
    {
        $pdf = AssignmentPdf::findOrFail($id);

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

    // Admin: Delete an Assignment PDF.
    public function destroy(Request $request, $id)
    {
        $pdf = AssignmentPdf::findOrFail($id);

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
            'message' => 'Assignment PDF deleted successfully.',
        ]);
    }
}

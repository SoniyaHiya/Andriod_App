<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\ClassRoutinePdf;
use App\Models\Group;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class ClassRoutinePdfController extends Controller
{
    // Admin: List PDFs.
    public function index(Request $request, $groupId)
    {
        $user = $request->user();

        $group = Group::findOrFail($groupId);

        if (!$group->isManagedBy($user)) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        return response()->json([
            'class_routine_pdfs' => $group->classRoutinePdfs()
                ->latest()
                ->get()
        ]);
    }

    // Student: List PDFs.
    public function studentIndex(Request $request, $groupId)
    {
        $student = $request->user();

        $group = Group::findOrFail($groupId);

        $isMember = $group->students()
            ->where('students.id', $student->id)
            ->exists();

        if (!$isMember) {
            return response()->json([
                'message' => 'You are not a member of this group.'
            ], 403);
        }

        return response()->json([
            'class_routine_pdfs' => $group->classRoutinePdfs()
                ->latest()
                ->get()
        ]);
    }

    // Admin: Upload a new standalone PDF.
    public function store(Request $request, $groupId)
    {
        $user = $request->user();

        $group = Group::findOrFail($groupId);

        if (!$group->isManagedBy($user)) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $request->validate([
            'pdf' => 'required|file|mimes:pdf|max:10240',
        ]);

        $file = $request->file('pdf');

        $path = $file->store('class_routine_pdfs', 'public');

        $pdf = $group->classRoutinePdfs()->create([
            'file_name' => $file->getClientOriginalName(),
            'pdf_path' => $path,
        ]);

        return response()->json([
            'message' => 'Class Schedule PDF uploaded successfully.',
            'class_routine_pdf' => $pdf,
        ], 201);
    }

    // Admin: Replace an existing PDF.
    public function replacePdf(Request $request, $id)
    {
        $user = $request->user();

        $pdf = ClassRoutinePdf::findOrFail($id);

        $group = $pdf->group;

        if (!$group->isManagedBy($user)) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $request->validate([
            'pdf' => 'required|file|mimes:pdf|max:10240',
        ]);

        $file = $request->file('pdf');

        if (Storage::disk('public')->exists($pdf->pdf_path)) {
            Storage::disk('public')->delete($pdf->pdf_path);
        }

        $path = $file->store('class_routine_pdfs', 'public');

        $pdf->update([
            'file_name' => $file->getClientOriginalName(),
            'pdf_path' => $path,
        ]);

        return response()->json([
            'message' => 'Class Schedule PDF replaced successfully.',
            'class_routine_pdf' => $pdf,
        ]);
    }

    // Admin or group Student: Download PDF.
    public function downloadPdf(Request $request, $id)
    {
        $user = $request->user();

        $pdf = ClassRoutinePdf::findOrFail($id);

        $group = $pdf->group;

        $isAdmin = $group->isManagedBy($user);

        $isStudent = $group->students()
            ->where('students.id', $user->id)
            ->exists();

        if (!$isAdmin && !$isStudent) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        if (!Storage::disk('public')->exists($pdf->pdf_path)) {
            return response()->json([
                'message' => 'PDF file not found.'
            ], 404);
        }

        return Storage::disk('public')->download(
            $pdf->pdf_path,
            $pdf->file_name
        );
    }

    // Admin: Delete a standalone PDF.
    public function destroy(Request $request, $id)
    {
        $user = $request->user();

        $pdf = ClassRoutinePdf::findOrFail($id);

        $group = $pdf->group;

        if (!$group->isManagedBy($user)) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        if (Storage::disk('public')->exists($pdf->pdf_path)) {
            Storage::disk('public')->delete($pdf->pdf_path);
        }

        $pdf->delete();

        return response()->json([
            'message' => 'Class Schedule PDF deleted successfully.'
        ]);
    }
}

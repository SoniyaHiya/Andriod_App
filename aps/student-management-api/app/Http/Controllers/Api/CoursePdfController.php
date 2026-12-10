<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\CoursePdf;
use App\Models\Group;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class CoursePdfController extends Controller
{
    // Check group management permission.
    private function canManageGroup($user, $group)
    {
        return $group->isManagedBy($user);
    }

    // Check student group membership.
    private function isGroupMember($user, $group)
    {
        return $group->students()
            ->where('students.id', $user->id)
            ->exists();
    }

    // Admin: View Course PDF Library.
    public function index(Request $request, $groupId)
    {
        $group = Group::findOrFail($groupId);

        if (!$this->canManageGroup($request->user(), $group)) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        return response()->json(
            CoursePdf::where('group_id', $groupId)
                ->latest()
                ->get()
        );
    }

    // Student: View Course PDF Library.
    public function studentIndex(Request $request, $groupId)
    {
        $group = Group::findOrFail($groupId);

        if (!$this->isGroupMember($request->user(), $group)) {
            return response()->json([
                'message' => 'You are not a member of this group.'
            ], 403);
        }

        return response()->json(
            CoursePdf::where('group_id', $groupId)
                ->latest()
                ->get()
        );
    }

    // Admin: Upload standalone PDF.
    public function store(Request $request, $groupId)
    {
        $group = Group::findOrFail($groupId);

        if (!$this->canManageGroup($request->user(), $group)) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $request->validate([
            'pdf' => 'required|file|mimes:pdf|max:10240',
        ]);

        $file = $request->file('pdf');

        $path = $file->store('course_pdfs', 'public');

        $pdf = CoursePdf::create([
            'group_id' => $groupId,
            'file_name' => $file->getClientOriginalName(),
            'pdf_path' => $path,
        ]);

        return response()->json([
            'message' => 'Course PDF uploaded successfully.',
            'pdf' => $pdf,
        ], 201);
    }

    // Admin: Replace PDF.
    public function replacePdf(Request $request, $id)
    {
        $pdf = CoursePdf::findOrFail($id);

        $group = Group::findOrFail($pdf->group_id);

        if (!$this->canManageGroup($request->user(), $group)) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $request->validate([
            'pdf' => 'required|file|mimes:pdf|max:10240',
        ]);

        $file = $request->file('pdf');

        if (
            $pdf->pdf_path &&
            Storage::disk('public')->exists($pdf->pdf_path)
        ) {
            Storage::disk('public')->delete($pdf->pdf_path);
        }

        $path = $file->store('course_pdfs', 'public');

        $pdf->update([
            'file_name' => $file->getClientOriginalName(),
            'pdf_path' => $path,
        ]);

        return response()->json([
            'message' => 'Course PDF replaced successfully.',
            'pdf' => $pdf,
        ]);
    }

    // Admin and Student: Download PDF.
    public function downloadPdf(Request $request, $id)
    {
        $pdf = CoursePdf::findOrFail($id);

        $group = Group::findOrFail($pdf->group_id);

        $user = $request->user();

        $isAdmin = $this->canManageGroup($user, $group);
        $isStudent = $this->isGroupMember($user, $group);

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

    // Admin: Delete only PDF.
    public function destroy(Request $request, $id)
    {
        $pdf = CoursePdf::findOrFail($id);

        $group = Group::findOrFail($pdf->group_id);

        if (!$this->canManageGroup($request->user(), $group)) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        if (
            $pdf->pdf_path &&
            Storage::disk('public')->exists($pdf->pdf_path)
        ) {
            Storage::disk('public')->delete($pdf->pdf_path);
        }

        $pdf->delete();

        return response()->json([
            'message' => 'Course PDF deleted successfully.'
        ]);
    }
}
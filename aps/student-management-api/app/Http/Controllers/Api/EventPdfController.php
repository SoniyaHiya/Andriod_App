<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\EventPdf;
use App\Models\Group;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class EventPdfController extends Controller
{
    // Check whether the logged-in user manages this group.
    private function canManageGroup($user, $group)
    {
        return $group->isManagedBy($user);
    }

    // Check whether the student belongs to this group.
    private function isGroupMember($user, $group)
    {
        return $group->students()
            ->where('students.id', $user->id)
            ->exists();
    }

    // Admin: View all standalone PDFs of a group.
    public function index(Request $request, $groupId)
    {
        $group = Group::findOrFail($groupId);

        if (!$this->canManageGroup($request->user(), $group)) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $pdfs = EventPdf::where('group_id', $groupId)
            ->latest()
            ->get();

        return response()->json($pdfs);
    }

    // Student: View all standalone PDFs of a group.
    public function studentIndex(Request $request, $groupId)
    {
        $group = Group::findOrFail($groupId);

        if (!$this->isGroupMember($request->user(), $group)) {
            return response()->json([
                'message' => 'You are not a member of this group.'
            ], 403);
        }

        $pdfs = EventPdf::where('group_id', $groupId)
            ->latest()
            ->get();

        return response()->json($pdfs);
    }

    // Admin: Upload a standalone PDF without creating an Event.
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

        $path = $file->store('event_pdfs', 'public');

        $pdf = EventPdf::create([
            'group_id' => $groupId,
            'file_name' => $file->getClientOriginalName(),
            'pdf_path' => $path,
        ]);

        return response()->json([
            'message' => 'PDF uploaded successfully.',
            'pdf' => $pdf,
        ], 201);
    }

    // Admin: Replace an existing standalone PDF.
    public function replacePdf(Request $request, $id)
    {
        $pdf = EventPdf::findOrFail($id);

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

        // Delete previous PDF.
        if ($pdf->pdf_path && Storage::disk('public')->exists($pdf->pdf_path)) {
            Storage::disk('public')->delete($pdf->pdf_path);
        }

        // Store replacement PDF.
        $path = $file->store('event_pdfs', 'public');

        $pdf->update([
            'file_name' => $file->getClientOriginalName(),
            'pdf_path' => $path,
        ]);

        return response()->json([
            'message' => 'PDF replaced successfully.',
            'pdf' => $pdf,
        ]);
    }

    // Student/Admin: Download standalone PDF.
    public function downloadPdf(Request $request, $id)
    {
        $pdf = EventPdf::findOrFail($id);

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

    // Admin: Delete a standalone PDF.
    public function destroy(Request $request, $id)
    {
        $pdf = EventPdf::findOrFail($id);

        $group = Group::findOrFail($pdf->group_id);

        if (!$this->canManageGroup($request->user(), $group)) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        if ($pdf->pdf_path && Storage::disk('public')->exists($pdf->pdf_path)) {
            Storage::disk('public')->delete($pdf->pdf_path);
        }

        $pdf->delete();

        return response()->json([
            'message' => 'PDF deleted successfully.'
        ]);
    }
}

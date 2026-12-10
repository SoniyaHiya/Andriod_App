<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Notice;
use App\Models\Group;
use App\Models\User;
use App\Models\Student;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class NoticeController extends Controller
{
    // Check whether admin can manage the group.
    private function authorizedAdmin($admin, $group)
    {
        return $admin instanceof User
            && $admin->is_admin
            && $group
            && $group->isManagedBy($admin);
    }

    // Show all notices of a managed group.
    public function index(Request $request, $groupId)
    {
        $admin = $request->user();

        $group = Group::find($groupId);

        if (!$this->authorizedAdmin($admin, $group)) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        return response()->json([
            'message' => 'Notices retrieved successfully.',
            'notices' => $group->notices()
                ->orderByDesc('date')
                ->get()
        ], 200);
    }

    // Show notices of a group joined by the student.
    public function studentIndex(Request $request, $groupId)
    {
        $student = $request->user();

        if (!$student instanceof Student) {
            return response()->json([
                'message' => 'Only students can view notices.'
            ], 403);
        }

        $group = $student->groups()
            ->where('groups.id', $groupId)
            ->first();

        if (!$group) {
            return response()->json([
                'message' => 'You have not joined this group.'
            ], 404);
        }

        return response()->json([
            'message' => 'Notices retrieved successfully.',
            'notices' => $group->notices()
                ->orderByDesc('date')
                ->get()
        ], 200);
    }

    // Create a new notice with optional PDF.
    public function store(Request $request)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $validated = $request->validate([
            'group_id' => 'required|exists:groups,id',
            'title' => 'required|string|max:255',
            'description' => 'required|string',
            'date' => 'required|date',
            'pdf' => 'nullable|file|mimes:pdf|max:10240',
        ]);

        $group = Group::find($validated['group_id']);

        if (!$this->authorizedAdmin($admin, $group)) {
            return response()->json([
                'message' => 'You cannot manage this group.'
            ], 403);
        }

        $pdfPath = null;

        if ($request->hasFile('pdf')) {
            $pdfPath = $request->file('pdf')
                ->store('notices', 'public');
        }

        $notice = $group->notices()->create([
            'title' => $validated['title'],
            'description' => $validated['description'],
            'date' => $validated['date'],
            'pdf_path' => $pdfPath,
        ]);

        return response()->json([
            'message' => 'Notice created successfully.',
            'notice' => $notice
        ], 201);
    }

    // Update notice information and optionally replace PDF.
    public function update(Request $request, $id)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $notice = Notice::find($id);

        if (!$notice) {
            return response()->json([
                'message' => 'Notice not found.'
            ], 404);
        }

        $group = Group::find($notice->group_id);

        if (!$this->authorizedAdmin($admin, $group)) {
            return response()->json([
                'message' => 'You cannot manage this notice.'
            ], 403);
        }

        $validated = $request->validate([
            'title' => 'required|string|max:255',
            'description' => 'required|string',
            'date' => 'required|date',
            'pdf' => 'nullable|file|mimes:pdf|max:10240',
        ]);

        $notice->update([
            'title' => $validated['title'],
            'description' => $validated['description'],
            'date' => $validated['date'],
        ]);

        if ($request->hasFile('pdf')) {
            if ($notice->pdf_path) {
                Storage::disk('public')->delete($notice->pdf_path);
            }

            $notice->pdf_path = $request->file('pdf')
                ->store('notices', 'public');

            $notice->save();
        }

        return response()->json([
            'message' => 'Notice updated successfully.',
            'notice' => $notice
        ], 200);
    }

    // Delete only the attached PDF.
    public function deletePdf(Request $request, $id)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $notice = Notice::find($id);

        if (!$notice) {
            return response()->json([
                'message' => 'Notice not found.'
            ], 404);
        }

        $group = Group::find($notice->group_id);

        if (!$this->authorizedAdmin($admin, $group)) {
            return response()->json([
                'message' => 'You cannot manage this notice.'
            ], 403);
        }

        if ($notice->pdf_path) {
            Storage::disk('public')->delete($notice->pdf_path);

            $notice->pdf_path = null;
            $notice->save();
        }

        return response()->json([
            'message' => 'Notice PDF deleted successfully.',
            'notice' => $notice
        ], 200);
    }

    // Student or authorized admin downloads the PDF.
    public function downloadPdf(Request $request, $id)
    {
        $notice = Notice::find($id);

        if (!$notice || !$notice->pdf_path ||
            !Storage::disk('public')->exists($notice->pdf_path)) {
            return response()->json([
                'message' => 'PDF not found.'
            ], 404);
        }

        $user = $request->user();
        $group = Group::find($notice->group_id);

        $isStudentMember = $user instanceof Student
            && $user->groups()
                ->where('groups.id', $notice->group_id)
                ->exists();

        $isAuthorizedAdmin = $this->authorizedAdmin($user, $group);

        if (!$isStudentMember && !$isAuthorizedAdmin) {
            return response()->json([
                'message' => 'You are not allowed to download this PDF.'
            ], 403);
        }

        return Storage::disk('public')->download(
            $notice->pdf_path,
            basename($notice->pdf_path)
        );
    }

    // Delete a complete notice and its PDF.
    public function destroy(Request $request, $id)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $notice = Notice::find($id);

        if (!$notice) {
            return response()->json([
                'message' => 'Notice not found.'
            ], 404);
        }

        $group = Group::find($notice->group_id);

        if (!$this->authorizedAdmin($admin, $group)) {
            return response()->json([
                'message' => 'You cannot manage this notice.'
            ], 403);
        }

        if ($notice->pdf_path) {
            Storage::disk('public')->delete($notice->pdf_path);
        }

        $notice->delete();

        return response()->json([
            'message' => 'Notice deleted successfully.'
        ], 200);
    }
}

<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Event;
use App\Models\Group;
use App\Models\Student;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class EventController extends Controller
{
    // Show all events of a managed group.
    public function index(Request $request, $groupId)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $group = Group::find($groupId);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.'
            ], 404);
        }

        return response()->json([
            'message' => 'Events retrieved successfully.',
            'events' => $group->events()
                ->orderBy('date')
                ->get()
        ], 200);
    }

    // Show events of a group joined by the student.
    public function studentIndex(Request $request, $groupId)
    {
        $student = $request->user();

        if (!$student instanceof Student) {
            return response()->json([
                'message' => 'Only students can view events.'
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
            'message' => 'Events retrieved successfully.',
            'events' => $group->events()
                ->orderBy('date')
                ->get()
        ], 200);
    }

    // Create a new event.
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
            'time' => 'required|date_format:H:i',
            'venue' => 'required|string|max:255',
        ]);

        $group = Group::find($validated['group_id']);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.'
            ], 403);
        }

        $event = $group->events()->create([
            'title' => $validated['title'],
            'description' => $validated['description'],
            'date' => $validated['date'],
            'time' => $validated['time'],
            'venue' => $validated['venue'],
        ]);

        return response()->json([
            'message' => 'Event created successfully.',
            'event' => $event
        ], 201);
    }

    // Update event information only.
    public function update(Request $request, $id)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $event = Event::find($id);

        if (!$event) {
            return response()->json([
                'message' => 'Event not found.'
            ], 404);
        }

        $group = Group::find($event->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this event.'
            ], 403);
        }

        $validated = $request->validate([
            'title' => 'required|string|max:255',
            'description' => 'required|string',
            'date' => 'required|date',
            'time' => 'required|date_format:H:i',
            'venue' => 'required|string|max:255',
        ]);

        $event->update($validated);

        return response()->json([
            'message' => 'Event updated successfully.',
            'event' => $event
        ], 200);
    }

    // Upload or replace only the event PDF.
    public function uploadPdf(Request $request, $id)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $event = Event::find($id);

        if (!$event) {
            return response()->json([
                'message' => 'Event not found.'
            ], 404);
        }

        $group = Group::find($event->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this event.'
            ], 403);
        }

        $validated = $request->validate([
            'pdf' => 'required|file|mimes:pdf|max:10240',
        ]);

        // Delete previous PDF when replacing.
        if ($event->pdf_path &&
            Storage::disk('public')->exists($event->pdf_path)) {
            Storage::disk('public')->delete($event->pdf_path);
        }

        // Store new PDF.
        $path = $request->file('pdf')->store('events', 'public');

        $event->pdf_path = $path;
        $event->save();

        return response()->json([
            'message' => 'Event PDF uploaded successfully.',
            'event' => $event
        ], 200);
    }

    // Delete only the event PDF.
    public function deletePdf(Request $request, $id)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $event = Event::find($id);

        if (!$event) {
            return response()->json([
                'message' => 'Event not found.'
            ], 404);
        }

        $group = Group::find($event->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this event.'
            ], 403);
        }

        if ($event->pdf_path &&
            Storage::disk('public')->exists($event->pdf_path)) {
            Storage::disk('public')->delete($event->pdf_path);
        }

        $event->pdf_path = null;
        $event->save();

        return response()->json([
            'message' => 'Event PDF deleted successfully.',
            'event' => $event
        ], 200);
    }

    // Download event PDF.
    public function downloadPdf(Request $request, $id)
    {
        $user = $request->user();

        $event = Event::find($id);

        if (!$event) {
            return response()->json([
                'message' => 'Event not found.'
            ], 404);
        }

        $group = Group::find($event->group_id);

        if (!$group) {
            return response()->json([
                'message' => 'Group not found.'
            ], 404);
        }

        // Student can download only from joined groups.
        if ($user instanceof Student) {
            $isMember = $user->groups()
                ->where('groups.id', $group->id)
                ->exists();

            if (!$isMember) {
                return response()->json([
                    'message' => 'You are not a member of this group.'
                ], 403);
            }
        }
        // Admin can download only from managed groups.
        elseif ($user instanceof User && $user->is_admin) {
            if (!$group->isManagedBy($user)) {
                return response()->json([
                    'message' => 'You cannot access this event.'
                ], 403);
            }
        } else {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        if (!$event->pdf_path ||
            !Storage::disk('public')->exists($event->pdf_path)) {
            return response()->json([
                'message' => 'PDF file not found.'
            ], 404);
        }

        return Storage::disk('public')->download(
            $event->pdf_path,
            'event_' . $event->id . '.pdf'
        );
    }

    // Delete complete event and its PDF.
    public function destroy(Request $request, $id)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $event = Event::find($id);

        if (!$event) {
            return response()->json([
                'message' => 'Event not found.'
            ], 404);
        }

        $group = Group::find($event->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this event.'
            ], 403);
        }

        // Delete attached PDF first.
        if ($event->pdf_path &&
            Storage::disk('public')->exists($event->pdf_path)) {
            Storage::disk('public')->delete($event->pdf_path);
        }

        $event->delete();

        return response()->json([
            'message' => 'Event deleted successfully.'
        ], 200);
    }
}

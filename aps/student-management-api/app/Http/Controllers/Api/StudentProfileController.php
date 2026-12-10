<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Student;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class StudentProfileController extends Controller
{
    public function update(Request $request)
    {
        $student = $request->user();

        if (!($student instanceof Student)) {
            return response()->json([
                'message' => 'Only students can update student profile.',
            ], 403);
        }

        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'registration_number' => [
                'required',
                'string',
                Rule::unique('students', 'registration_number')
                    ->ignore($student->id),
            ],
            'department' => 'nullable|string|max:255',
            'session' => 'nullable|string|max:255',
        ]);

        $student->name = $validated['name'];
        $student->registration_number = $validated['registration_number'];
        $student->department = $validated['department'] ?? null;
        $student->session = $validated['session'] ?? null;

        $student->save();

        return response()->json([
            'message' => 'Profile updated successfully.',
            'user' => $student,
        ], 200);
    }
}

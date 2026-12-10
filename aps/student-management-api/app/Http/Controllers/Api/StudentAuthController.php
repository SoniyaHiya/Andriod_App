<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Student;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;

class StudentAuthController extends Controller
{
    // Student Registration
    public function register(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'name' => 'required|string|max:255',
            'registration_number' => 'required|string|max:50|unique:students,registration_number',
            'department' => 'required|string|max:255',
            'session' => 'required|string|max:50',
            'password' => 'required|string|min:8|confirmed',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'message' => 'Validation failed',
                'errors' => $validator->errors(),
            ], 422);
        }

        $student = Student::create([
            'name' => $request->name,
            'registration_number' => $request->registration_number,
            'department' => $request->department,
            'session' => $request->session,
            'password' => Hash::make($request->password),
        ]);

        $student->makeHidden(['password']);

        return response()->json([
            'message' => 'Student registered successfully',
            'student' => $student,
        ], 201);
    }

    // Student Login
    public function login(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'registration_number' => 'required|string',
            'password' => 'required|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'message' => 'Validation failed',
                'errors' => $validator->errors(),
            ], 422);
        }

        $student = Student::where(
            'registration_number',
            $request->registration_number
        )->first();

        if (
            !$student ||
            !Hash::check($request->password, $student->password)
        ) {
            return response()->json([
                'message' => 'Invalid registration number or password',
            ], 401);
        }

        $token = $student->createToken('student-token')->plainTextToken;

        $student->makeHidden(['password']);

        return response()->json([
            'message' => 'Login successful',
            'student' => $student,
            'token' => $token,
        ], 200);
    }
}

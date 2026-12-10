<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Models\Student;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;

class AdminAuthController extends Controller
{
    // Admin Registration
    public function register(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'name' => 'required|string|max:255',
            'password' => 'required|string|min:8',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'message' => 'Validation failed',
                'errors' => $validator->errors(),
            ], 422);
        }

        // Check whether another admin already uses this password.
        $admins = User::where('is_admin', true)->get(['password']);

        foreach ($admins as $admin) {
            if (Hash::check($request->password, $admin->password)) {
                return response()->json([
                    'message' => 'This password is already used by another admin.',
                ], 422);
            }
        }

        $admin = new User();
        $admin->name = $request->name;
        $admin->password = Hash::make($request->password);
        $admin->is_admin = true;
        $admin->save();

        $admin->makeHidden(['password']);

        return response()->json([
            'message' => 'Admin registered successfully',
            'admin' => $admin,
        ], 201);
    }

    // Admin Login
    public function login(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'login_id' => 'required|string',
            'password' => 'required|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'message' => 'Validation failed',
                'errors' => $validator->errors(),
            ], 422);
        }

        $loginId = $request->login_id;
        $password = $request->password;

        $admin = null;

        // Promoted Admin Login using Student Registration Number.
        $student = Student::where('registration_number', $loginId)->first();

        if ($student && $student->admin_user_id !== null) {
            $admin = User::where('id', $student->admin_user_id)
                ->where('is_admin', true)
                ->first();

            if ($admin && !Hash::check($password, $admin->password)) {
                $admin = null;
            }
        }

        // Original Admin Login using Admin Name.
        if (!$admin) {
            $admins = User::where('name', $loginId)
                ->where('is_admin', true)
                ->get();

            foreach ($admins as $item) {
                if (Hash::check($password, $item->password)) {
                    $admin = $item;
                    break;
                }
            }
        }

        if (!$admin) {
            return response()->json([
                'message' => 'Invalid admin login ID or password.',
            ], 401);
        }

        $token = $admin->createToken('admin-token')->plainTextToken;

        $admin->makeHidden(['password']);

        return response()->json([
            'message' => 'Admin login successful',
            'admin' => $admin,
            'token' => $token,
        ], 200);
    }
}
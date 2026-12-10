
<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

// Import Controllers
use App\Http\Controllers\Api\CourseController;
use App\Http\Controllers\Api\CoursePdfController;
use App\Http\Controllers\Api\StudentController;
use App\Http\Controllers\Api\StudentAuthController;
use App\Http\Controllers\Api\AdminAuthController;
use App\Http\Controllers\Api\PromoteStudentController;
use App\Http\Controllers\Api\GroupController;
use App\Http\Controllers\Api\GroupJoinController;
use App\Http\Controllers\Api\MyGroupsController;
use App\Http\Controllers\Api\AdminMyGroupsController;
use App\Http\Controllers\Api\AdminGroupController;
use App\Http\Controllers\Api\ClassRoutineController;
use App\Http\Controllers\Api\ClassRoutinePdfController;
use App\Http\Controllers\Api\AssignmentController;
use App\Http\Controllers\Api\AssignmentPdfController;
use App\Http\Controllers\Api\NoticeController;
use App\Http\Controllers\Api\NoticePdfController;
use App\Http\Controllers\Api\ExamScheduleController;
use App\Http\Controllers\Api\ExamSchedulePdfController;
use App\Http\Controllers\Api\EventController;
use App\Http\Controllers\Api\EventPdfController;
use App\Http\Controllers\Api\StudentGroupMembersController;
use App\Http\Controllers\Api\StudentProfileController;


// Get Logged-in User Information
Route::get('/user', function (Request $request) {
    return $request->user();
})->middleware('auth:sanctum');


// Admin Registration API
Route::post('/admin/register', [AdminAuthController::class, 'register']);

// Admin Login API
Route::post('/admin/login', [AdminAuthController::class, 'login']);

// Student Registration API
Route::post('/register', [StudentAuthController::class, 'register']);

// Student Login API
Route::post('/login', [StudentAuthController::class, 'login']);

// Student CRUD API
Route::apiResource('students', StudentController::class);


// Protected APIs
Route::middleware('auth:sanctum')->group(function () {

    // Student Profile Update
    Route::put('/student/profile', [StudentProfileController::class, 'update']);


    // Group Members and Group-specific Admin Promotion
    Route::get('/admin/groups/{groupId}/members', [PromoteStudentController::class, 'members']);
    Route::post('/admin/groups/{groupId}/promote-student', [PromoteStudentController::class, 'promote']);

    // Student Group Members
    Route::get('/student/groups/{groupId}/members', [StudentGroupMembersController::class, 'index']);


    // Group Management Routes
    Route::post('/groups', [GroupController::class, 'store']);
    Route::get('/admin/my-groups', [AdminMyGroupsController::class, 'index']);
    Route::put('/admin/groups/{id}', [AdminGroupController::class, 'update']);
    Route::delete('/admin/groups/{id}', [AdminGroupController::class, 'destroy']);


    // Student Group Routes
    Route::post('/groups/join', [GroupJoinController::class, 'join']);
    Route::get('/my-groups', [MyGroupsController::class, 'index']);
    Route::delete('/groups/{groupId}/leave', [GroupJoinController::class, 'leave']);


    // ==========================================
    // Course Management Routes
    // ==========================================

    Route::get('/admin/groups/{groupId}/courses', [CourseController::class, 'index']);
    Route::get('/student/groups/{groupId}/courses', [CourseController::class, 'studentIndex']);
    Route::post('/admin/courses', [CourseController::class, 'store']);
    Route::put('/admin/courses/{id}', [CourseController::class, 'update']);
    Route::delete('/admin/courses/{id}', [CourseController::class, 'destroy']);


    // ==========================================
    // Standalone Course PDF Library Routes
    // ==========================================

    Route::get('/admin/groups/{groupId}/course-pdfs', [CoursePdfController::class, 'index']);
    Route::get('/student/groups/{groupId}/course-pdfs', [CoursePdfController::class, 'studentIndex']);
    Route::post('/admin/groups/{groupId}/course-pdfs', [CoursePdfController::class, 'store']);
    Route::post('/admin/course-pdfs/{id}/replace', [CoursePdfController::class, 'replacePdf']);
    Route::get('/course-pdfs/{id}/download', [CoursePdfController::class, 'downloadPdf']);
    Route::delete('/admin/course-pdfs/{id}', [CoursePdfController::class, 'destroy']);


    // ==========================================
    // Class Routine Management Routes
    // ==========================================

    Route::get('/admin/groups/{groupId}/class-routines', [ClassRoutineController::class, 'index']);
    Route::get('/student/groups/{groupId}/class-routines', [ClassRoutineController::class, 'studentIndex']);
    Route::post('/admin/class-routines', [ClassRoutineController::class, 'store']);
    Route::put('/admin/class-routines/{id}', [ClassRoutineController::class, 'update']);

    // Existing Class Routine Attached PDF Routes
    Route::get('/class-routines/{id}/pdf', [ClassRoutineController::class, 'downloadPdf']);
    Route::delete('/admin/class-routines/{id}/pdf', [ClassRoutineController::class, 'deletePdf']);

    // Delete Complete Class Routine
    Route::delete('/admin/class-routines/{id}', [ClassRoutineController::class, 'destroy']);


    // ==========================================
    // Standalone Class Schedule PDF Library Routes
    // ==========================================

    Route::get('/admin/groups/{groupId}/class-routine-pdfs', [ClassRoutinePdfController::class, 'index']);
    Route::get('/student/groups/{groupId}/class-routine-pdfs', [ClassRoutinePdfController::class, 'studentIndex']);
    Route::post('/admin/groups/{groupId}/class-routine-pdfs', [ClassRoutinePdfController::class, 'store']);
    Route::post('/admin/class-routine-pdfs/{id}/replace', [ClassRoutinePdfController::class, 'replacePdf']);
    Route::get('/class-routine-pdfs/{id}/download', [ClassRoutinePdfController::class, 'downloadPdf']);
    Route::delete('/admin/class-routine-pdfs/{id}', [ClassRoutinePdfController::class, 'destroy']);


    // ==========================================
    // Assignment Management Routes
    // ==========================================

    Route::get('/admin/groups/{groupId}/assignments', [AssignmentController::class, 'index']);
    Route::get('/student/groups/{groupId}/assignments', [AssignmentController::class, 'studentIndex']);
    Route::post('/admin/assignments', [AssignmentController::class, 'store']);
    Route::put('/admin/assignments/{id}', [AssignmentController::class, 'update']);

    // Existing Assignment Attached PDF Routes
    Route::get('/assignments/{id}/pdf', [AssignmentController::class, 'downloadPdf']);
    Route::delete('/admin/assignments/{id}/pdf', [AssignmentController::class, 'deletePdf']);

    // Delete Complete Assignment
    Route::delete('/admin/assignments/{id}', [AssignmentController::class, 'destroy']);


    // ==========================================
    // Standalone Assignment PDF Library Routes
    // ==========================================

    Route::get('/admin/groups/{groupId}/assignment-pdfs', [AssignmentPdfController::class, 'index']);
    Route::get('/student/groups/{groupId}/assignment-pdfs', [AssignmentPdfController::class, 'studentIndex']);
    Route::post('/admin/groups/{groupId}/assignment-pdfs', [AssignmentPdfController::class, 'store']);
    Route::post('/admin/assignment-pdfs/{id}/replace', [AssignmentPdfController::class, 'replacePdf']);
    Route::get('/assignment-pdfs/{id}/download', [AssignmentPdfController::class, 'downloadPdf']);
    Route::delete('/admin/assignment-pdfs/{id}', [AssignmentPdfController::class, 'destroy']);


    // ==========================================
    // Notice Management Routes
    // ==========================================

    Route::get('/admin/groups/{groupId}/notices', [NoticeController::class, 'index']);
    Route::get('/student/groups/{groupId}/notices', [NoticeController::class, 'studentIndex']);
    Route::post('/admin/notices', [NoticeController::class, 'store']);
    Route::put('/admin/notices/{id}', [NoticeController::class, 'update']);

    // Notice Attached PDF Routes
    Route::get('/notices/{id}/pdf', [NoticeController::class, 'downloadPdf']);
    Route::delete('/admin/notices/{id}/pdf', [NoticeController::class, 'deletePdf']);

    // Delete Complete Notice
    Route::delete('/admin/notices/{id}', [NoticeController::class, 'destroy']);


    // ==========================================
    // Standalone Notice PDF Library Routes
    // ==========================================

    Route::get('/admin/groups/{groupId}/notice-pdfs', [NoticePdfController::class, 'index']);
    Route::get('/student/groups/{groupId}/notice-pdfs', [NoticePdfController::class, 'studentIndex']);
    Route::post('/admin/groups/{groupId}/notice-pdfs', [NoticePdfController::class, 'store']);
    Route::post('/admin/notice-pdfs/{id}/replace', [NoticePdfController::class, 'replacePdf']);
    Route::get('/notice-pdfs/{id}/download', [NoticePdfController::class, 'downloadPdf']);
    Route::delete('/admin/notice-pdfs/{id}', [NoticePdfController::class, 'destroy']);


    // ==========================================
    // Exam Schedule Management Routes
    // ==========================================

    Route::get('/admin/groups/{groupId}/exam-schedules', [ExamScheduleController::class, 'index']);
    Route::get('/student/groups/{groupId}/exam-schedules', [ExamScheduleController::class, 'studentIndex']);
    Route::post('/admin/exam-schedules', [ExamScheduleController::class, 'store']);
    Route::put('/admin/exam-schedules/{id}', [ExamScheduleController::class, 'update']);

    // Existing Exam Schedule Attached PDF Routes
    Route::get('/exam-schedules/{id}/pdf', [ExamScheduleController::class, 'downloadPdf']);
    Route::delete('/admin/exam-schedules/{id}/pdf', [ExamScheduleController::class, 'deletePdf']);

    // Delete Complete Exam Schedule
    Route::delete('/admin/exam-schedules/{id}', [ExamScheduleController::class, 'destroy']);


    // ==========================================
    // Standalone Exam Schedule PDF Library Routes
    // ==========================================

    Route::get('/admin/groups/{groupId}/exam-schedule-pdfs', [ExamSchedulePdfController::class, 'index']);
    Route::get('/student/groups/{groupId}/exam-schedule-pdfs', [ExamSchedulePdfController::class, 'studentIndex']);
    Route::post('/admin/groups/{groupId}/exam-schedule-pdfs', [ExamSchedulePdfController::class, 'store']);
    Route::post('/admin/exam-schedule-pdfs/{id}/replace', [ExamSchedulePdfController::class, 'replacePdf']);
    Route::get('/exam-schedule-pdfs/{id}/download', [ExamSchedulePdfController::class, 'downloadPdf']);
    Route::delete('/admin/exam-schedule-pdfs/{id}', [ExamSchedulePdfController::class, 'destroy']);


    // ==========================================
    // Event Management Routes
    // ==========================================

    Route::get('/admin/groups/{groupId}/events', [EventController::class, 'index']);
    Route::get('/student/groups/{groupId}/events', [EventController::class, 'studentIndex']);
    Route::post('/admin/events', [EventController::class, 'store']);
    Route::put('/admin/events/{id}', [EventController::class, 'update']);

    // Event-specific PDF Routes
    Route::post('/admin/events/{id}/pdf', [EventController::class, 'uploadPdf']);
    Route::get('/events/{id}/pdf', [EventController::class, 'downloadPdf']);
    Route::delete('/admin/events/{id}/pdf', [EventController::class, 'deletePdf']);

    // Delete Complete Event
    Route::delete('/admin/events/{id}', [EventController::class, 'destroy']);


    // ==========================================
    // Standalone Event PDF Library Routes
    // ==========================================

    Route::get('/admin/groups/{groupId}/event-pdfs', [EventPdfController::class, 'index']);
    Route::get('/student/groups/{groupId}/event-pdfs', [EventPdfController::class, 'studentIndex']);
    Route::post('/admin/groups/{groupId}/event-pdfs', [EventPdfController::class, 'store']);
    Route::post('/admin/event-pdfs/{id}/replace', [EventPdfController::class, 'replacePdf']);
    Route::get('/event-pdfs/{id}/download', [EventPdfController::class, 'downloadPdf']);
    Route::delete('/admin/event-pdfs/{id}', [EventPdfController::class, 'destroy']);

});

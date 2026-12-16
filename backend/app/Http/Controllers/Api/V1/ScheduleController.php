<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Traits\ApiResponseTrait;
use App\Models\Schedule;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ScheduleController extends Controller
{
    use ApiResponseTrait;

    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $query = Schedule::query()
            ->whereBelongsTo($user)
            ->currentSemester();

        if ($request->filled('day')) {
            $query->forDay(ucfirst(strtolower($request->string('day')->toString())));
        }

        $schedules = $query
            ->orderByRaw("CASE day WHEN 'Monday' THEN 1 WHEN 'Tuesday' THEN 2 WHEN 'Wednesday' THEN 3 WHEN 'Thursday' THEN 4 WHEN 'Friday' THEN 5 WHEN 'Saturday' THEN 6 WHEN 'Sunday' THEN 7 ELSE 8 END")
            ->orderBy('time_start')
            ->orderBy('id')
            ->get();

        $grouped = $schedules->groupBy('day');
        $days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

        $weeklySchedule = collect($days)->map(fn (string $day): array => [
            'day' => $day,
            'classes' => $grouped->get($day, collect())->values(),
        ]);

        $uniqueSubjects = $schedules->unique('subject_code');

        return $this->successResponse([
            'student' => [
                'id' => $user->id,
                'name' => $user->name,
                'student_id' => $user->student_id,
            ],
            'weekly_schedule' => $weeklySchedule,
            'summary' => [
                'total_subjects' => $uniqueSubjects->count(),
                'total_units' => $uniqueSubjects->sum('units'),
                'school_year' => '2025-2026',
                'semester' => '1st',
            ],
        ], 'Schedule retrieved successfully.');
    }
}

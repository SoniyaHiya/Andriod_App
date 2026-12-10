import 'package:flutter/material.dart';

import 'student_courses_screen.dart';
import 'student_class_schedule_screen.dart';
import 'student_assignments_screen.dart';
import 'student_notices_screen.dart';
import 'student_exam_schedule_screen.dart';
import 'student_events_screen.dart';
import 'student_reminder_screen.dart';
import 'student_group_members_screen.dart';
import 'student_profile_screen.dart';
import 'student_group_settings_screen.dart';

class StudentGroupDashboardScreen extends StatelessWidget {
  final Map<String, dynamic> group;
  final String token;

  const StudentGroupDashboardScreen({
    super.key,
    required this.group,
    required this.token,
  });

  Widget detailRow(String title, dynamic value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: Colors.deepPurpleAccent, size: 24),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  value?.toString().isNotEmpty == true
                      ? value.toString()
                      : 'Not specified',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget featureCard(String title, IconData icon, VoidCallback onTap) {
    return Card(
      color: const Color(0xFF24243A),
      elevation: 3,
      shadowColor: Colors.deepPurpleAccent.withValues(alpha: 0.15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: Colors.deepPurpleAccent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, size: 32, color: Colors.deepPurpleAccent),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void openFeature(BuildContext context, String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$title screen will be connected next.')),
    );
  }

  void openCourses(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentCoursesScreen(token: token, group: group),
      ),
    );
  }

  void openClassSchedule(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            StudentClassScheduleScreen(token: token, group: group),
      ),
    );
  }

  void openAssignments(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            StudentAssignmentsScreen(token: token, group: group),
      ),
    );
  }

  void openNotices(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentNoticesScreen(token: token, group: group),
      ),
    );
  }

  void openExamSchedule(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            StudentExamScheduleScreen(token: token, group: group),
      ),
    );
  }

  void openEvents(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentEventsScreen(token: token, group: group),
      ),
    );
  }

  void openReminders(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentReminderScreen(token: token, group: group),
      ),
    );
  }

  void openGroupMembers(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            StudentGroupMembersScreen(token: token, group: group),
      ),
    );
  }

  void openProfile(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentProfileScreen(token: token),
      ),
    );
  }

  Future<void> openSettings(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            StudentGroupSettingsScreen(token: token, group: group),
      ),
    );

    if (result == 'left' && context.mounted) {
      Navigator.pop(context, 'left');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171727),

      appBar: AppBar(
        title: const Text('Group Dashboard'),
        backgroundColor: const Color(0xFF24243A),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () {
              openFeature(context, 'Notifications');
            },
            icon: const Icon(
              Icons.notifications_outlined,
              color: Colors.deepPurpleAccent,
            ),
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),

            const Icon(Icons.groups, size: 70, color: Colors.deepPurpleAccent),

            const SizedBox(height: 12),

            Text(
              group['name']?.toString() ?? 'Group Name',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),

            const SizedBox(height: 25),

            Card(
              color: const Color(0xFF24243A),
              elevation: 3,
              shadowColor: Colors.deepPurpleAccent.withValues(alpha: 0.15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    detailRow(
                      'Department',
                      group['department'],
                      Icons.school_outlined,
                    ),
                    const Divider(color: Colors.white24),
                    detailRow(
                      'Session',
                      group['session'],
                      Icons.calendar_today,
                    ),
                    const Divider(color: Colors.white24),
                    detailRow('Year', group['year'], Icons.date_range),
                    const Divider(color: Colors.white24),
                    detailRow('Semester', group['semester'], Icons.menu_book),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'Academic Information',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),

            const SizedBox(height: 12),

            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.15,
              children: [
                featureCard(
                  'Courses',
                  Icons.menu_book,
                  () => openCourses(context),
                ),
                featureCard(
                  'Class Schedule',
                  Icons.calendar_month,
                  () => openClassSchedule(context),
                ),
                featureCard(
                  'Assignments',
                  Icons.assignment_outlined,
                  () => openAssignments(context),
                ),
                featureCard(
                  'Notices',
                  Icons.campaign_outlined,
                  () => openNotices(context),
                ),
                featureCard(
                  'Exam Schedule',
                  Icons.event_note,
                  () => openExamSchedule(context),
                ),
                featureCard('Events', Icons.event, () => openEvents(context)),
                featureCard(
                  'Reminders',
                  Icons.notifications_active_outlined,
                  () => openReminders(context),
                ),
                featureCard(
                  'Group Members',
                  Icons.people_alt_outlined,
                  () => openGroupMembers(context),
                ),
                featureCard(
                  'My Profile',
                  Icons.person_outline,
                  () => openProfile(context),
                ),
                featureCard(
                  'Settings',
                  Icons.settings_outlined,
                  () => openSettings(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

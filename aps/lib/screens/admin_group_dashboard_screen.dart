import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'admin_reminder_screen.dart';
import 'admin_notices_screen.dart';
import 'admin_assignments_screen.dart';
import 'admin_class_routine_screen.dart';
import 'admin_courses_screen.dart';
import 'admin_exam_schedule_screen.dart';
import 'admin_events_screen.dart';
import 'admin_group_members_screen.dart';
import 'admin_profile_screen.dart';
import 'admin_group_settings_screen.dart';

class AdminGroupDashboardScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const AdminGroupDashboardScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<AdminGroupDashboardScreen> createState() =>
      _AdminGroupDashboardScreenState();
}

class _AdminGroupDashboardScreenState extends State<AdminGroupDashboardScreen> {
  late Map<String, dynamic> selectedGroup;

  List<dynamic> groups = [];

  bool isLoading = false;

  final List<Map<String, dynamic>> features = [
    {'title': 'Courses', 'icon': Icons.menu_book_rounded},
    {'title': 'Class Schedule', 'icon': Icons.calendar_month_rounded},
    {'title': 'Assignments', 'icon': Icons.assignment_rounded},
    {'title': 'Notices', 'icon': Icons.notifications_active_rounded},
    {'title': 'Exam Schedule', 'icon': Icons.event_note_rounded},
    {'title': 'Events', 'icon': Icons.event_available_rounded},
    {'title': 'Reminder', 'icon': Icons.alarm_rounded},
    {'title': 'Group Members', 'icon': Icons.groups_rounded},
    {'title': 'My Profile', 'icon': Icons.person_rounded},
    {'title': 'Settings', 'icon': Icons.settings_rounded},
  ];

  @override
  void initState() {
    super.initState();

    selectedGroup = Map<String, dynamic>.from(widget.group);

    fetchAdminGroups();
  }

  // Fetch all groups accessible to this admin.
  Future<void> fetchAdminGroups() async {
    setState(() {
      isLoading = true;
    });

    try {
      final response = await http.get(
        Uri.parse('http://10.0.2.2:8000/api/admin/my-groups'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (!mounted) return;

        setState(() {
          groups = data['groups'] ?? [];
          isLoading = false;
        });
      } else {
        if (!mounted) return;

        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }
  }

  // Change selected group.
  void changeGroup(Map<String, dynamic> newGroup) {
    setState(() {
      selectedGroup = newGroup;
    });
  }

  // Open the selected feature screen.
  Future<void> openFeature(String title) async {
    if (title == 'Courses') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              AdminCoursesScreen(token: widget.token, group: selectedGroup),
        ),
      );
    } else if (title == 'Class Schedule') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AdminClassRoutineScreen(
            token: widget.token,
            group: selectedGroup,
          ),
        ),
      );
    } else if (title == 'Assignments') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              AdminAssignmentsScreen(token: widget.token, group: selectedGroup),
        ),
      );
    } else if (title == 'Notices') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              AdminNoticesScreen(token: widget.token, group: selectedGroup),
        ),
      );
    } else if (title == 'Exam Schedule') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AdminExamScheduleScreen(
            token: widget.token,
            group: selectedGroup,
          ),
        ),
      );
    } else if (title == 'Events') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              AdminEventsScreen(token: widget.token, group: selectedGroup),
        ),
      );
    } else if (title == 'Reminder') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              AdminReminderScreen(token: widget.token, group: selectedGroup),
        ),
      );
    } else if (title == 'Group Members') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AdminGroupMembersScreen(
            token: widget.token,
            group: selectedGroup,
          ),
        ),
      );
    } else if (title == 'My Profile') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AdminProfileScreen(token: widget.token),
        ),
      );
    } else if (title == 'Settings') {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AdminGroupSettingsScreen(
            token: widget.token,
            group: selectedGroup,
          ),
        ),
      );

      if (!mounted) return;

      if (result == 'deleted') {
        Navigator.pop(context);
      } else if (result is Map) {
        setState(() {
          selectedGroup = Map<String, dynamic>.from(result);
        });

        await fetchAdminGroups();
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$title screen will be added next.')),
      );
    }
  }

  // Build one dashboard card.
  Widget dashboardCard(String title, IconData icon) {
    return Card(
      color: const Color(0xFF24243A),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => openFeature(title),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 22),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 37, color: Colors.deepPurpleAccent),
              const SizedBox(height: 13),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171727),
      appBar: AppBar(
        title: const Text('Group Dashboard'),
        backgroundColor: const Color(0xFF24243A),
        foregroundColor: Colors.white,
        automaticallyImplyLeading: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Selected Group',
                style: TextStyle(fontSize: 14, color: Colors.white70),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                decoration: BoxDecoration(
                  color: const Color(0xFF24243A),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.deepPurpleAccent),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: groups.any((g) => g['id'] == selectedGroup['id'])
                        ? selectedGroup['id'] as int
                        : null,
                    hint: Text(
                      selectedGroup['name'] ?? 'Select Group',
                      style: const TextStyle(color: Colors.white),
                    ),
                    isExpanded: true,
                    dropdownColor: const Color(0xFF24243A),
                    iconEnabledColor: Colors.white,
                    items: groups.map((group) {
                      return DropdownMenuItem<int>(
                        value: group['id'] as int,
                        child: Text(
                          group['name'] ?? 'Group',
                          style: const TextStyle(color: Colors.white),
                        ),
                      );
                    }).toList(),
                    onChanged: (id) {
                      if (id == null) return;

                      final newGroup = groups.firstWhere((g) => g['id'] == id);

                      changeGroup(Map<String, dynamic>.from(newGroup));
                    },
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                selectedGroup['name'] ?? 'My Group',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Manage your academic activities',
                style: TextStyle(fontSize: 14, color: Colors.white60),
              ),
              const SizedBox(height: 25),
              const Text(
                'Academic Management',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 15),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: features.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 1.25,
                ),
                itemBuilder: (context, index) {
                  final feature = features[index];

                  return dashboardCard(feature['title'], feature['icon']);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

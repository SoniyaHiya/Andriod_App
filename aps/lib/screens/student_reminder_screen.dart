import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class StudentReminderScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const StudentReminderScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<StudentReminderScreen> createState() => _StudentReminderScreenState();
}

class _StudentReminderScreenState extends State<StudentReminderScreen> {
  final String baseUrl = 'http://10.0.2.2:8000/api';

  List<Map<String, dynamic>> reminders = [];
  bool isLoading = true;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    fetchReminders();
  }

  // Convert API response into a list of records.
  List<dynamic> getRecords(dynamic data, String key) {
    if (data is List) {
      return data;
    }

    if (data is Map && data[key] is List) {
      return data[key];
    }

    return [];
  }

  // Fetch all reminders from the student's joined group.
  Future<void> fetchReminders() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      final headers = {
        'Accept': 'application/json',
        'Authorization': 'Bearer ${widget.token}',
      };

      final groupId = widget.group['id'];

      final responses = await Future.wait([
        http.get(
          Uri.parse('$baseUrl/student/groups/$groupId/assignments'),
          headers: headers,
        ),
        http.get(
          Uri.parse('$baseUrl/student/groups/$groupId/notices'),
          headers: headers,
        ),
        http.get(
          Uri.parse('$baseUrl/student/groups/$groupId/events'),
          headers: headers,
        ),
        http.get(
          Uri.parse('$baseUrl/student/groups/$groupId/exam-schedules'),
          headers: headers,
        ),
      ]);

      for (final response in responses) {
        if (response.statusCode != 200) {
          throw Exception('Unable to load reminders.');
        }
      }

      final assignmentData = jsonDecode(responses[0].body);
      final noticeData = jsonDecode(responses[1].body);
      final eventData = jsonDecode(responses[2].body);
      final examData = jsonDecode(responses[3].body);

      final List<Map<String, dynamic>> loadedReminders = [];

      // Add assignment reminders only when deadline exists.
      for (final item in getRecords(assignmentData, 'assignments')) {
        final deadline = item['deadline'];

        if (deadline == null || deadline.toString().isEmpty) {
          continue;
        }

        final date = DateTime.tryParse(deadline.toString());

        if (date == null) continue;

        loadedReminders.add({
          'type': 'Assignment Deadline',
          'title': item['title'] ?? 'Assignment',
          'description': item['description'] ?? '',
          'date': date,
        });
      }

      // Add notice reminders.
      for (final item in getRecords(noticeData, 'notices')) {
        final date = DateTime.tryParse(item['date'].toString());

        if (date == null) continue;

        loadedReminders.add({
          'type': 'Notice',
          'title': item['title'] ?? 'Notice',
          'description': item['description'] ?? '',
          'date': date,
        });
      }

      // Add event reminders.
      for (final item in getRecords(eventData, 'events')) {
        final date = DateTime.tryParse(
          '${item['date']} ${item['time'] ?? '00:00:00'}',
        );

        if (date == null) continue;

        loadedReminders.add({
          'type': 'Event',
          'title': item['title'] ?? 'Event',
          'description': item['description'] ?? '',
          'date': date,
          'extra': item['venue'] ?? '',
        });
      }

      // Add exam schedule reminders.
      for (final item in getRecords(examData, 'exam_schedules')) {
        final date = DateTime.tryParse(
          '${item['date']} ${item['time'] ?? '00:00:00'}',
        );

        if (date == null) continue;

        loadedReminders.add({
          'type': 'Exam Schedule',
          'title': item['exam_name'] ?? 'Exam',
          'description': item['details'] ?? '',
          'date': date,
          'extra': item['room'] ?? '',
        });
      }

      // Sort reminders by date.
      loadedReminders.sort((a, b) => a['date'].compareTo(b['date']));

      if (!mounted) return;

      setState(() {
        reminders = loadedReminders;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  // Select an icon for each reminder type.
  IconData getReminderIcon(String type) {
    switch (type) {
      case 'Assignment Deadline':
        return Icons.assignment_rounded;
      case 'Notice':
        return Icons.notifications_active_rounded;
      case 'Event':
        return Icons.event_available_rounded;
      case 'Exam Schedule':
        return Icons.school_rounded;
      default:
        return Icons.alarm_rounded;
    }
  }

  // Format reminder date and time.
  String formatDate(DateTime date) {
    final localDate = date.toLocal();

    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    final year = localDate.year;

    final hour = localDate.hour.toString().padLeft(2, '0');
    final minute = localDate.minute.toString().padLeft(2, '0');

    return '$day/$month/$year  $hour:$minute';
  }

  // Build one reminder card.
  Widget reminderCard(Map<String, dynamic> reminder) {
    final type = reminder['type'] as String;

    return Card(
      color: const Color(0xFF24243A),
      margin: const EdgeInsets.only(bottom: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: CircleAvatar(
          backgroundColor: Colors.deepPurple.withValues(alpha: 0.2),
          child: Icon(getReminderIcon(type), color: Colors.deepPurpleAccent),
        ),
        title: Text(
          reminder['title'],
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                type,
                style: const TextStyle(
                  color: Colors.deepPurpleAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                formatDate(reminder['date']),
                style: const TextStyle(color: Colors.white70),
              ),
              if ((reminder['description'] ?? '').toString().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(
                    reminder['description'],
                    style: const TextStyle(color: Colors.white60),
                  ),
                ),
              if ((reminder['extra'] ?? '').toString().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(
                    reminder['extra'],
                    style: const TextStyle(color: Colors.white60),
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
        title: const Text('Reminders'),
        backgroundColor: const Color(0xFF24243A),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: fetchReminders,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : errorMessage.isNotEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    errorMessage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              )
            : reminders.isEmpty
            ? const Center(
                child: Text(
                  'No reminders available yet.',
                  style: TextStyle(color: Colors.white70),
                ),
              )
            : RefreshIndicator(
                onRefresh: fetchReminders,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      widget.group['name'] ?? 'My Group',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 18),
                    ...reminders.map(reminderCard),
                  ],
                ),
              ),
      ),
    );
  }
}

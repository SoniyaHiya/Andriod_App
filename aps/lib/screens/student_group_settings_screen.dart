import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class StudentGroupSettingsScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const StudentGroupSettingsScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<StudentGroupSettingsScreen> createState() =>
      _StudentGroupSettingsScreenState();
}

class _StudentGroupSettingsScreenState
    extends State<StudentGroupSettingsScreen> {
  bool isLeaving = false;

  Future<void> leaveGroup() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF24243A),
        title: const Text(
          'Leave Group?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to leave this group?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Leave',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() {
      isLeaving = true;
    });

    try {
      final groupId = widget.group['id'];

      final response = await http.delete(
        Uri.parse('http://10.0.2.2:8000/api/groups/$groupId/leave'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? 'You left the group.')),
        );

        Navigator.pop(context, 'left');
      } else {
        setState(() {
          isLeaving = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? 'Unable to leave group.')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLeaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Something went wrong. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171727),
      appBar: AppBar(
        title: const Text('Group Settings'),
        backgroundColor: const Color(0xFF24243A),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: const Color(0xFF24243A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.groups,
                  color: Colors.deepPurpleAccent,
                  size: 30,
                ),
                title: Text(
                  widget.group['name']?.toString() ?? 'Group',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: const Text(
                  'Joined Group',
                  style: TextStyle(color: Colors.white60),
                ),
              ),
            ),
            const SizedBox(height: 25),
            const Text(
              'Group Actions',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              color: const Color(0xFF24243A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: ListTile(
                leading: const Icon(Icons.logout, color: Colors.redAccent),
                title: const Text(
                  'Leave Group',
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: const Text(
                  'Remove yourself from this group',
                  style: TextStyle(color: Colors.white60),
                ),
                trailing: isLeaving
                    ? const CircularProgressIndicator(
                        color: Colors.deepPurpleAccent,
                      )
                    : const Icon(
                        Icons.arrow_forward_ios,
                        color: Colors.white60,
                        size: 16,
                      ),
                onTap: isLeaving ? null : leaveGroup,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

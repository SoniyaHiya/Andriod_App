import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'admin_update_group_screen.dart';

class AdminGroupDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> group;
  final String token;

  const AdminGroupDetailsScreen({
    super.key,
    required this.group,
    required this.token,
  });

  @override
  State<AdminGroupDetailsScreen> createState() =>
      _AdminGroupDetailsScreenState();
}

class _AdminGroupDetailsScreenState extends State<AdminGroupDetailsScreen> {
  // Store current group information.
  late Map<String, dynamic> group;

  bool isDeleting = false;

  @override
  void initState() {
    super.initState();
    group = Map<String, dynamic>.from(widget.group);
  }

  // Open Update Group screen.
  Future<void> openUpdateScreen() async {
    final updatedGroup = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            AdminUpdateGroupScreen(token: widget.token, group: group),
      ),
    );

    // Update details after successful changes.
    if (updatedGroup != null && mounted) {
      setState(() {
        group = Map<String, dynamic>.from(updatedGroup);
      });
    }
  }

  // Show confirmation before deleting group.
  Future<void> confirmDeleteGroup() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Group?'),
        content: Text(
          'Are you sure you want to delete "${group['name']}"? '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      deleteGroup();
    }
  }

  // Delete group through Laravel API.
  Future<void> deleteGroup() async {
    setState(() {
      isDeleting = true;
    });

    try {
      final response = await http.delete(
        Uri.parse('http://10.0.2.2:8000/api/admin/groups/${group['id']}'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      setState(() {
        isDeleting = false;
      });

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(data['message'] ?? 'Group deleted successfully.'),
          ),
        );

        // Return to My Groups screen after deletion.
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? 'Failed to delete group.')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isDeleting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot connect to server.')),
      );
    }
  }

  // Display one group information row.
  Widget detailRow(String title, dynamic value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: Colors.indigo, size: 24),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.blueGrey, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  value?.toString().isNotEmpty == true
                      ? value.toString()
                      : 'Not specified',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF202B55),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FF),
      appBar: AppBar(
        title: const Text('Group Details'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 15),

            const Icon(Icons.groups, size: 75, color: Colors.indigo),

            const SizedBox(height: 12),

            Text(
              group['name'] ?? 'Group Name',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: Color(0xFF202B55),
              ),
            ),

            const SizedBox(height: 25),

            Card(
              color: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    detailRow(
                      'Group Name',
                      group['name'],
                      Icons.groups_outlined,
                    ),
                    const Divider(),

                    detailRow(
                      'Department',
                      group['department'],
                      Icons.school_outlined,
                    ),
                    const Divider(),

                    detailRow(
                      'Session',
                      group['session'],
                      Icons.calendar_today,
                    ),
                    const Divider(),

                    detailRow('Year', group['year'], Icons.date_range),
                    const Divider(),

                    detailRow('Semester', group['semester'], Icons.menu_book),
                    const Divider(),

                    detailRow('Join Code', group['join_code'], Icons.vpn_key),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 25),

            // Update Group button.
            ElevatedButton.icon(
              onPressed: isDeleting ? null : openUpdateScreen,
              icon: const Icon(Icons.edit),
              label: const Text('Update Group'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 25,
                  vertical: 13,
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Delete Group button.
            ElevatedButton.icon(
              onPressed: isDeleting ? null : confirmDeleteGroup,
              icon: const Icon(Icons.delete_outline),
              label: isDeleting
                  ? const Text('Deleting...')
                  : const Text('Delete Group'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 25,
                  vertical: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

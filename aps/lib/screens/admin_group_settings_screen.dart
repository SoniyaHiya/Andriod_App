import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminGroupSettingsScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const AdminGroupSettingsScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<AdminGroupSettingsScreen> createState() =>
      _AdminGroupSettingsScreenState();
}

class _AdminGroupSettingsScreenState extends State<AdminGroupSettingsScreen> {
  final String baseUrl = 'http://10.0.2.2:8000/api';

  final nameController = TextEditingController();
  final joinCodeController = TextEditingController();
  final departmentController = TextEditingController();
  final sessionController = TextEditingController();
  final yearController = TextEditingController();
  final semesterController = TextEditingController();

  bool isLoading = true;
  bool isSaving = false;
  bool isOwner = false;

  @override
  void initState() {
    super.initState();

    nameController.text = widget.group['name']?.toString() ?? '';
    joinCodeController.text = widget.group['join_code']?.toString() ?? '';
    departmentController.text = widget.group['department']?.toString() ?? '';
    sessionController.text = widget.group['session']?.toString() ?? '';
    yearController.text = widget.group['year']?.toString() ?? '';
    semesterController.text = widget.group['semester']?.toString() ?? '';

    checkOwner();
  }

  // Check whether the logged-in user is the original group owner.
  Future<void> checkOwner() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/user'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (response.statusCode == 200) {
        final user = jsonDecode(response.body);

        if (!mounted) return;

        setState(() {
          isOwner =
              user['id'].toString() == widget.group['admin_id'].toString();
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

  // Update group information.
  Future<void> updateGroup() async {
    if (nameController.text.trim().isEmpty ||
        joinCodeController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Group Name and Join Code are required.')),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final response = await http.put(
        Uri.parse('$baseUrl/admin/groups/${widget.group['id']}'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({
          'name': nameController.text.trim(),
          'join_code': joinCodeController.text.trim().toUpperCase(),
          'department': departmentController.text.trim(),
          'session': sessionController.text.trim(),
          'year': yearController.text.trim(),
          'semester': semesterController.text.trim(),
        }),
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          isSaving = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(data['message'] ?? 'Group updated successfully.'),
          ),
        );

        Navigator.pop(context, data['group']);
      } else {
        setState(() {
          isSaving = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? 'Failed to update group.')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSaving = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Something went wrong.')));
    }
  }

  // Delete group.
  Future<void> deleteGroup() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Group?'),
        content: const Text(
          'Are you sure you want to delete this group? '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() {
      isSaving = true;
    });

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/groups/${widget.group['id']}'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      setState(() {
        isSaving = false;
      });

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(data['message'] ?? 'Group deleted successfully.'),
          ),
        );

        Navigator.pop(context, 'deleted');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? 'Failed to delete group.')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSaving = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Something went wrong.')));
    }
  }

  Widget buildField(
    String label,
    TextEditingController controller, {
    bool enabled = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        enabled: enabled,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white70),
          filled: true,
          fillColor: const Color(0xFF24243A),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.white24),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.white24),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    joinCodeController.dispose();
    departmentController.dispose();
    sessionController.dispose();
    yearController.dispose();
    semesterController.dispose();

    super.dispose();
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
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Group Information',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isOwner ? 'You are the original group owner.' : 'You are a promoted group admin. You can only view these settings.',
                    style: const TextStyle(color: Colors.white60),
                  ),
                  const SizedBox(height: 25),

                  buildField('Group Name', nameController, enabled: isOwner),

                  buildField('Join Code', joinCodeController, enabled: isOwner),

                  buildField(
                    'Department',
                    departmentController,
                    enabled: isOwner,
                  ),

                  buildField('Session', sessionController, enabled: isOwner),

                  buildField('Year', yearController, enabled: isOwner),

                  buildField('Semester', semesterController, enabled: isOwner),

                  if (isOwner) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: isSaving ? null : updateGroup,
                        icon: const Icon(Icons.save),
                        label: Text(isSaving ? 'Saving...' : 'Save Changes'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurpleAccent,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: isSaving ? null : deleteGroup,
                        icon: const Icon(Icons.delete),
                        label: const Text('Delete Group'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

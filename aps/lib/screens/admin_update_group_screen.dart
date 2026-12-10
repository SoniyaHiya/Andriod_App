import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminUpdateGroupScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const AdminUpdateGroupScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<AdminUpdateGroupScreen> createState() => _AdminUpdateGroupScreenState();
}

class _AdminUpdateGroupScreenState extends State<AdminUpdateGroupScreen> {
  // Text controllers for group information.
  late TextEditingController nameController;
  late TextEditingController departmentController;
  late TextEditingController sessionController;
  late TextEditingController yearController;
  late TextEditingController semesterController;
  late TextEditingController joinCodeController;

  bool isLoading = false;

  @override
  void initState() {
    super.initState();

    // Load existing group information into fields.
    nameController = TextEditingController(text: widget.group['name'] ?? '');

    departmentController = TextEditingController(
      text: widget.group['department'] ?? '',
    );

    sessionController = TextEditingController(
      text: widget.group['session'] ?? '',
    );

    yearController = TextEditingController(text: widget.group['year'] ?? '');

    semesterController = TextEditingController(
      text: widget.group['semester'] ?? '',
    );

    joinCodeController = TextEditingController(
      text: widget.group['join_code'] ?? '',
    );
  }

  // Update Group API.
  Future<void> updateGroup() async {
    if (nameController.text.trim().isEmpty ||
        joinCodeController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Group Name and Join Code are required.')),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final response = await http.put(
        Uri.parse(
          'http://10.0.2.2:8000/api/admin/groups/${widget.group['id']}',
        ),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({
          'name': nameController.text.trim(),
          'department': departmentController.text.trim(),
          'session': sessionController.text.trim(),
          'year': yearController.text.trim(),
          'semester': semesterController.text.trim(),
          'join_code': joinCodeController.text.trim().toUpperCase(),
        }),
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(data['message'] ?? 'Group updated successfully.'),
          ),
        );

        // Return updated group information.
        Navigator.pop(context, data['group']);
      } else {
        String message = data['message'] ?? 'Failed to update group.';

        if (data['errors'] != null) {
          message = data['errors'].values.first[0];
        }

        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot connect to server.')),
      );
    }
  }

  // Release controllers.
  @override
  void dispose() {
    nameController.dispose();
    departmentController.dispose();
    sessionController.dispose();
    yearController.dispose();
    semesterController.dispose();
    joinCodeController.dispose();

    super.dispose();
  }

  // Reusable text field.
  Widget buildField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        enabled: !isLoading,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FF),

      appBar: AppBar(
        title: const Text('Update Group'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.edit_note, size: 70, color: Colors.indigo),

              const SizedBox(height: 15),

              const Text(
                'Update Group Information',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF202B55),
                ),
              ),

              const SizedBox(height: 30),

              buildField(
                label: 'Group Name',
                controller: nameController,
                icon: Icons.groups_outlined,
              ),

              buildField(
                label: 'Department',
                controller: departmentController,
                icon: Icons.school_outlined,
              ),

              buildField(
                label: 'Session',
                controller: sessionController,
                icon: Icons.calendar_today,
              ),

              buildField(
                label: 'Year',
                controller: yearController,
                icon: Icons.date_range,
              ),

              buildField(
                label: 'Semester',
                controller: semesterController,
                icon: Icons.menu_book,
              ),

              buildField(
                label: 'Join Code',
                controller: joinCodeController,
                icon: Icons.vpn_key,
              ),

              const SizedBox(height: 10),

              Center(
                child: SizedBox(
                  width: 160,
                  height: 45,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : updateGroup,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'Save Changes',
                            style: TextStyle(fontSize: 15),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

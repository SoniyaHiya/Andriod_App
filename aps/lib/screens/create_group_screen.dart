import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class CreateGroupScreen extends StatefulWidget {
  final String token;

  const CreateGroupScreen({super.key, required this.token});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final nameController = TextEditingController();
  final departmentController = TextEditingController();
  final sessionController = TextEditingController();
  final yearController = TextEditingController();
  final semesterController = TextEditingController();
  final joinCodeController = TextEditingController();

  bool isLoading = false;

  // Create Group API.
  Future<void> createGroup() async {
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
      final response = await http.post(
        Uri.parse('http://10.0.2.2:8000/api/groups'),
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

      if (response.statusCode == 201) {
        String joinCode = data['group']['join_code'];

        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('Group Created Successfully!'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 55),
                const SizedBox(height: 15),
                const Text('Your Group Join Code is:'),
                const SizedBox(height: 10),
                SelectableText(
                  joinCode,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.indigo,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Share this code with your students.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  nameController.clear();
                  departmentController.clear();
                  sessionController.clear();
                  yearController.clear();
                  semesterController.clear();
                  joinCodeController.clear();
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
      } else {
        String message = data['message'] ?? 'Failed to create group.';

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
    bool required = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        enabled: !isLoading,
        decoration: InputDecoration(
          labelText: required ? '$label *' : label,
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
        title: const Text('Create Group'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.groups, size: 70, color: Colors.indigo),

              const SizedBox(height: 15),

              const Text(
                'Create Your Group',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF202B55),
                ),
              ),

              const SizedBox(height: 25),

              buildField(
                label: 'Group Name',
                controller: nameController,
                icon: Icons.groups_outlined,
                required: true,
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
                label: 'Your Custom Join Code',
                controller: joinCodeController,
                icon: Icons.vpn_key,
                required: true,
              ),

              const Padding(
                padding: EdgeInsets.only(bottom: 20),
                child: Text(
                  'Use 4-20 English letters or numbers. '
                  'This code must be unique.',
                  style: TextStyle(color: Colors.blueGrey, fontSize: 13),
                ),
              ),

              Center(
                child: SizedBox(
                  width: 150,
                  height: 45,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : createGroup,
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
                            'Create Group',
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

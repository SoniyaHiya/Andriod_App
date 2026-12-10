import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class StudentProfileScreen extends StatefulWidget {
  final String token;

  const StudentProfileScreen({super.key, required this.token});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  Map<String, dynamic>? user;
  bool isLoading = true;
  bool isEditing = false;
  bool isSaving = false;

  final nameController = TextEditingController();
  final registrationController = TextEditingController();
  final departmentController = TextEditingController();
  final sessionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchProfile();
  }

  @override
  void dispose() {
    nameController.dispose();
    registrationController.dispose();
    departmentController.dispose();
    sessionController.dispose();
    super.dispose();
  }

  Future<void> fetchProfile() async {
    try {
      final response = await http.get(
        Uri.parse('http://10.0.2.2:8000/api/user'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          user = data;
          isLoading = false;
        });

        nameController.text = user!['name']?.toString() ?? '';
        registrationController.text =
            user!['registration_number']?.toString() ?? '';
        departmentController.text = user!['department']?.toString() ?? '';
        sessionController.text = user!['session']?.toString() ?? '';
      } else {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });
    }
  }

  void startEditing() {
    nameController.text = user!['name']?.toString() ?? '';
    registrationController.text =
        user!['registration_number']?.toString() ?? '';
    departmentController.text = user!['department']?.toString() ?? '';
    sessionController.text = user!['session']?.toString() ?? '';

    setState(() {
      isEditing = true;
    });
  }

  Future<void> updateProfile() async {
    if (nameController.text.trim().isEmpty ||
        registrationController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Name and Registration Number are required.'),
        ),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final response = await http.put(
        Uri.parse('http://10.0.2.2:8000/api/student/profile'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({
          'name': nameController.text.trim(),
          'registration_number': registrationController.text.trim(),
          'department': departmentController.text.trim(),
          'session': sessionController.text.trim(),
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        setState(() {
          user = data['user'];
          isEditing = false;
          isSaving = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        setState(() {
          isSaving = false;
        });

        String message = data['message'] ?? 'Profile update failed.';

        if (data['errors'] != null) {
          final errors = data['errors'] as Map<String, dynamic>;
          message = errors.values.first[0].toString();
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      setState(() {
        isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Something went wrong. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget profileDetail(String title, dynamic value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 15),
      child: Row(
        children: [
          Icon(icon, color: Colors.deepPurpleAccent, size: 25),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white60, fontSize: 13),
                ),
                const SizedBox(height: 5),
                Text(
                  value?.toString().isNotEmpty == true
                      ? value.toString()
                      : 'Not specified',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget editField(
    String label,
    TextEditingController controller,
    IconData icon,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white70),
          prefixIcon: Icon(icon, color: Colors.deepPurpleAccent),
          filled: true,
          fillColor: const Color(0xFF171727),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.white24),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: Colors.deepPurpleAccent,
              width: 2,
            ),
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
        title: const Text('My Profile'),
        backgroundColor: const Color(0xFF24243A),
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.deepPurpleAccent),
            )
          : user == null
          ? const Center(
              child: Text(
                'Unable to load profile.',
                style: TextStyle(color: Colors.white70),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  const CircleAvatar(
                    radius: 55,
                    backgroundColor: Colors.deepPurpleAccent,
                    child: Icon(Icons.person, size: 65, color: Colors.white),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    user!['name']?.toString() ?? 'Student',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 25),

                  if (!isEditing)
                    Card(
                      color: const Color(0xFF24243A),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            profileDetail(
                              'Name',
                              user!['name'],
                              Icons.person_outline,
                            ),
                            const Divider(color: Colors.white24),
                            profileDetail(
                              'Account ID',
                              user!['id'],
                              Icons.badge_outlined,
                            ),
                            const Divider(color: Colors.white24),
                            profileDetail(
                              'Registration Number',
                              user!['registration_number'],
                              Icons.confirmation_number_outlined,
                            ),
                            const Divider(color: Colors.white24),
                            profileDetail(
                              'Department',
                              user!['department'],
                              Icons.school_outlined,
                            ),
                            const Divider(color: Colors.white24),
                            profileDetail(
                              'Session',
                              user!['session'],
                              Icons.calendar_today,
                            ),
                          ],
                        ),
                      ),
                    ),

                  if (isEditing)
                    Card(
                      color: const Color(0xFF24243A),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            editField(
                              'Name',
                              nameController,
                              Icons.person_outline,
                            ),
                            editField(
                              'Registration Number',
                              registrationController,
                              Icons.confirmation_number_outlined,
                            ),
                            editField(
                              'Department',
                              departmentController,
                              Icons.school_outlined,
                            ),
                            editField(
                              'Session',
                              sessionController,
                              Icons.calendar_today,
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 25),

                  if (!isEditing)
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: startEditing,
                        icon: const Icon(Icons.edit),
                        label: const Text(
                          'Edit Profile',
                          style: TextStyle(fontSize: 16),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurpleAccent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),

                  if (isEditing)
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isSaving
                                ? null
                                : () {
                                    setState(() {
                                      isEditing = false;
                                    });
                                  },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white54),
                              padding: const EdgeInsets.symmetric(vertical: 15),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: isSaving ? null : updateProfile,
                            icon: isSaving
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.save),
                            label: Text(
                              isSaving ? 'Saving...' : 'Save Changes',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurpleAccent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
    );
  }
}

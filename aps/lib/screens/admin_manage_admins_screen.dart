import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminManageAdminsScreen extends StatefulWidget {
  final String token;

  const AdminManageAdminsScreen({super.key, required this.token});

  @override
  State<AdminManageAdminsScreen> createState() =>
      _AdminManageAdminsScreenState();
}

class _AdminManageAdminsScreenState extends State<AdminManageAdminsScreen> {
  List students = [];

  bool isLoading = true;
  String? promotingRegistrationNumber;

  @override
  void initState() {
    super.initState();
    fetchStudents();
  }

  // Fetch students who are not admins yet.
  Future<void> fetchStudents() async {
    setState(() {
      isLoading = true;
    });

    try {
      final response = await http.get(
        Uri.parse('http://10.0.2.2:8000/api/admin/students-for-promotion'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          students = data['students'];
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });

        showMessage('Failed to load students.');
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });

      showMessage('Unable to connect to server.');
    }
  }

  // Promote selected student.
  Future<void> promoteStudent(String registrationNumber) async {
    setState(() {
      promotingRegistrationNumber = registrationNumber;
    });

    try {
      final response = await http.post(
        Uri.parse('http://10.0.2.2:8000/api/admin/promote-student'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({'registration_number': registrationNumber}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        showMessage('Student promoted to Admin successfully.');

        await fetchStudents();
      } else {
        showMessage(data['message'] ?? 'Promotion failed.');
      }
    } catch (e) {
      showMessage('Unable to connect to server.');
    }

    if (mounted) {
      setState(() {
        promotingRegistrationNumber = null;
      });
    }
  }

  // Show confirmation before promotion.
  void confirmPromotion(Map student) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Promote to Admin?'),
          content: Text(
            'Are you sure you want to promote ${student['name']} to Admin?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                promoteStudent(student['registration_number']);
              },
              child: const Text('Promote'),
            ),
          ],
        );
      },
    );
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FF),

      appBar: AppBar(
        title: const Text('Manage Admins'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),

      body: RefreshIndicator(
        onRefresh: fetchStudents,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : students.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 250),
                  Center(
                    child: Text(
                      'No students available for promotion.',
                      style: TextStyle(fontSize: 16, color: Colors.blueGrey),
                    ),
                  ),
                ],
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: students.length,
                itemBuilder: (context, index) {
                  final student = students[index];

                  final registrationNumber = student['registration_number'];

                  final isPromoting =
                      promotingRegistrationNumber == registrationNumber;

                  return Card(
                    elevation: 3,
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            student['name'] ?? '',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF202B55),
                            ),
                          ),

                          const SizedBox(height: 8),

                          Text(
                            'Registration Number: $registrationNumber',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.blueGrey,
                            ),
                          ),

                          const SizedBox(height: 15),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed:
                                  isPromoting ||
                                      promotingRegistrationNumber != null
                                  ? null
                                  : () => confirmPromotion(student),
                              icon: isPromoting
                                  ? const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.admin_panel_settings),
                              label: Text(
                                isPromoting
                                    ? 'Promoting...'
                                    : 'Promote to Admin',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.indigo,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

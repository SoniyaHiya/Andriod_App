import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class StudentRegisterScreen extends StatefulWidget {
  const StudentRegisterScreen({super.key});

  @override
  State<StudentRegisterScreen> createState() => _StudentRegisterScreenState();
}

class _StudentRegisterScreenState extends State<StudentRegisterScreen> {
  final nameController = TextEditingController();
  final registrationController = TextEditingController();
  final departmentController = TextEditingController();
  final sessionController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool hidePassword = true;
  bool hideConfirmPassword = true;
  bool isLoading = false;

  final String apiUrl = 'http://10.0.2.2:8000/api/register';

  @override
  void dispose() {
    nameController.dispose();
    registrationController.dispose();
    departmentController.dispose();
    sessionController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> registerStudent() async {
    final name = nameController.text.trim();
    final registrationNumber = registrationController.text.trim();
    final department = departmentController.text.trim();
    final session = sessionController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    if (name.isEmpty ||
        registrationNumber.isEmpty ||
        department.isEmpty ||
        session.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      showMessage('Please fill in all fields.', isError: true);
      return;
    }

    if (password.length < 8) {
      showMessage(
        'Password must contain at least 8 characters.',
        isError: true,
      );
      return;
    }

    if (password != confirmPassword) {
      showMessage('Passwords do not match.', isError: true);
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final response = await http
          .post(
            Uri.parse(apiUrl),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'name': name,
              'registration_number': registrationNumber,
              'department': department,
              'session': session,
              'password': password,
              'password_confirmation': confirmPassword,
            }),
          )
          .timeout(const Duration(seconds: 20));

      debugPrint('Register Status: ${response.statusCode}');
      debugPrint('Register Response: ${response.body}');

      final dynamic decoded = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 201) {
        showMessage('Registration successful! Please login.');
        Navigator.pop(context);
      } else {
        final Map<String, dynamic> data = decoded is Map<String, dynamic>
            ? decoded
            : {};

        String message =
            data['message']?.toString() ??
            'Registration failed. Please try again.';

        final errors = data['errors'];

        if (errors is Map && errors.isNotEmpty) {
          final firstError = errors.values.first;

          if (firstError is List && firstError.isNotEmpty) {
            message = firstError.first.toString();
          }
        }

        showMessage(message, isError: true);
      }
    } catch (e, stackTrace) {
      debugPrint('Register Error: $e');
      debugPrint('Register StackTrace: $stackTrace');

      if (!mounted) return;

      showMessage('Cannot connect to server. Details: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  void showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FF),
      appBar: AppBar(
        title: const Text('Student Registration'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.school, size: 65, color: Colors.indigo),
                const SizedBox(height: 12),
                const Text(
                  'Create Student Account',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF202B55),
                  ),
                ),
                const SizedBox(height: 28),

                TextField(
                  controller: nameController,
                  enabled: !isLoading,
                  decoration: inputDecoration(
                    'Full Name',
                    Icons.person_outline,
                  ),
                ),
                const SizedBox(height: 16),

                TextField(
                  controller: registrationController,
                  enabled: !isLoading,
                  decoration: inputDecoration(
                    'Registration Number',
                    Icons.badge_outlined,
                  ),
                ),
                const SizedBox(height: 16),

                TextField(
                  controller: departmentController,
                  enabled: !isLoading,
                  decoration: inputDecoration(
                    'Department',
                    Icons.school_outlined,
                  ),
                ),
                const SizedBox(height: 16),

                TextField(
                  controller: sessionController,
                  enabled: !isLoading,
                  decoration: inputDecoration(
                    'Session',
                    Icons.calendar_month_outlined,
                  ),
                ),
                const SizedBox(height: 16),

                TextField(
                  controller: passwordController,
                  enabled: !isLoading,
                  obscureText: hidePassword,
                  decoration: inputDecoration(
                    'Password',
                    Icons.lock_outline,
                    suffixIcon: IconButton(
                      onPressed: isLoading
                          ? null
                          : () {
                              setState(() {
                                hidePassword = !hidePassword;
                              });
                            },
                      icon: Icon(
                        hidePassword ? Icons.visibility_off : Icons.visibility,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                TextField(
                  controller: confirmPasswordController,
                  enabled: !isLoading,
                  obscureText: hideConfirmPassword,
                  decoration: inputDecoration(
                    'Confirm Password',
                    Icons.lock_reset,
                    suffixIcon: IconButton(
                      onPressed: isLoading
                          ? null
                          : () {
                              setState(() {
                                hideConfirmPassword = !hideConfirmPassword;
                              });
                            },
                      icon: Icon(
                        hideConfirmPassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 26),

                Center(
                  child: ElevatedButton(
                    onPressed: isLoading ? null : registerStudent,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6A1B9A),
                      foregroundColor: Colors.white,
                      elevation: 2,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Register',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 14),

                Center(
                  child: TextButton(
                    onPressed: isLoading ? null : () => Navigator.pop(context),
                    child: const Text('Already have an account? Login'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration inputDecoration(
    String label,
    IconData icon, {
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    );
  }
}

import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FF),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 30),

                const Icon(Icons.school, size: 75, color: Colors.indigo),

                const SizedBox(height: 24),

                const Text(
                  'Academic Planning and Student Management System',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF202B55),
                  ),
                ),

                const SizedBox(height: 12),

                const Text(
                  'APSM',
                  style: TextStyle(fontSize: 19, color: Colors.blueGrey),
                ),

                const SizedBox(height: 45),

                roleCard(
                  context,
                  Icons.person,
                  'Student',
                  'Access your academic information',
                ),

                const SizedBox(height: 18),

                roleCard(
                  context,
                  Icons.admin_panel_settings,
                  'Admin',
                  'Manage students and academic records',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget roleCard(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
  ) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE1E3F0)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFEEEEFF),
          child: Icon(icon, color: Colors.indigo),
        ),
        title: Text(
          title,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(subtitle),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 17,
          color: Colors.blueGrey,
        ),
        onTap: () {
          if (title == 'Student') {
            Navigator.pushNamed(context, '/student-login');
          } else {
            Navigator.pushNamed(context, '/admin-login');
          }
        },
      ),
    );
  }
}

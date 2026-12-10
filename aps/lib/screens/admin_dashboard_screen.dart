import 'package:flutter/material.dart';

import 'create_group_screen.dart';
import 'admin_my_groups_screen.dart';
import 'admin_manage_admins_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  final String token;

  const AdminDashboardScreen({super.key, required this.token});

  void openCreateGroup(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CreateGroupScreen(token: token)),
    );
  }

  void openMyGroups(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminMyGroupsScreen(token: token),
      ),
    );
  }

  void openManageAdmins(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminManageAdminsScreen(token: token),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FF),

      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),

            const Text(
              'Welcome, Admin!',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: Color(0xFF202B55),
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Manage your academic groups',
              style: TextStyle(fontSize: 15, color: Colors.blueGrey),
            ),

            const SizedBox(height: 30),

            dashboardCard(
              icon: Icons.folder_open,
              title: 'My Groups',
              description: 'View and manage your created groups',
              onTap: () => openMyGroups(context),
            ),

            const SizedBox(height: 20),

            dashboardCard(
              icon: Icons.add_circle_outline,
              title: 'Create Group',
              description: 'Create a new academic group',
              onTap: () => openCreateGroup(context),
            ),

            const SizedBox(height: 20),

            dashboardCard(
              icon: Icons.admin_panel_settings,
              title: 'Manage Admins',
              description: 'View students and promote them to Admin',
              onTap: () => openManageAdmins(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget dashboardCard({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 3,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Row(
            children: [
              Icon(icon, size: 45, color: Colors.indigo),

              const SizedBox(width: 18),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF202B55),
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.blueGrey,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.arrow_forward_ios,
                size: 18,
                color: Colors.indigo,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

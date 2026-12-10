import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'admin_group_details_screen.dart';
import 'admin_group_dashboard_screen.dart';

class AdminMyGroupsScreen extends StatefulWidget {
  final String token;

  const AdminMyGroupsScreen({super.key, required this.token});

  @override
  State<AdminMyGroupsScreen> createState() => _AdminMyGroupsScreenState();
}

class _AdminMyGroupsScreenState extends State<AdminMyGroupsScreen> {
  List<dynamic> groups = [];

  bool isLoading = true;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();

    // Load admin's groups when the screen opens.
    fetchMyGroups();
  }

  // Fetch groups created by the logged-in admin.
  Future<void> fetchMyGroups() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      final response = await http.get(
        Uri.parse('http://10.0.2.2:8000/api/admin/my-groups'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          groups = data['groups'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() {
          errorMessage = data['message'] ?? 'Failed to load groups.';
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Cannot connect to server.';
        isLoading = false;
      });
    }
  }

  // Open Group Dashboard screen.
  void openGroupDashboard(dynamic group) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminGroupDashboardScreen(
          group: Map<String, dynamic>.from(group),
          token: widget.token,
        ),
      ),
    ).then((_) {
      fetchMyGroups();
    });
  }

  // Open Group Details screen.
  void openGroupDetails(dynamic group) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminGroupDetailsScreen(
          group: Map<String, dynamic>.from(group),
          token: widget.token,
        ),
      ),
    ).then((_) {
      // Refresh groups when returning from Group Details.
      fetchMyGroups();
    });
  }

  // Display one group card.
  Widget groupCard(dynamic group) {
    return Card(
      color: Colors.white,
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),

        // Tap the card to open Group Dashboard.
        onTap: () => openGroupDashboard(group),

        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              const Icon(Icons.groups, size: 42, color: Colors.indigo),

              const SizedBox(width: 15),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group['name'] ?? 'Group Name',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF202B55),
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      'Join Code: ${group['join_code'] ?? 'N/A'}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.blueGrey,
                      ),
                    ),
                  ],
                ),
              ),

              // Open Group Details using this icon.
              IconButton(
                onPressed: () => openGroupDetails(group),
                icon: const Icon(Icons.info_outline, color: Colors.indigo),
                tooltip: 'Group Details',
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FF),

      appBar: AppBar(
        title: const Text('My Groups'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,

        actions: [
          IconButton(
            onPressed: fetchMyGroups,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.indigo))
          : errorMessage.isNotEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 55,
                      color: Colors.red,
                    ),

                    const SizedBox(height: 12),

                    Text(
                      errorMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 15),
                    ),

                    const SizedBox(height: 15),

                    ElevatedButton(
                      onPressed: fetchMyGroups,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigo,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            )
          : groups.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.folder_open,
                    size: 65,
                    color: Colors.blueGrey,
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'You have not created any groups yet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: Colors.blueGrey),
                  ),

                  const SizedBox(height: 15),

                  ElevatedButton.icon(
                    onPressed: fetchMyGroups,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: fetchMyGroups,
              color: Colors.indigo,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'Your Created Groups',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF202B55),
                    ),
                  ),

                  const SizedBox(height: 18),

                  ...groups.map((group) => groupCard(group)),
                ],
              ),
            ),
    );
  }
}

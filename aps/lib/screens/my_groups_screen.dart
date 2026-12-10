import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'join_group_screen.dart';
import 'student_group_dashboard_screen.dart';

class MyGroupsScreen extends StatefulWidget {
  final String token;

  const MyGroupsScreen({super.key, required this.token});

  @override
  State<MyGroupsScreen> createState() => _MyGroupsScreenState();
}

class _MyGroupsScreenState extends State<MyGroupsScreen> {
  List<dynamic> groups = [];
  bool isLoading = true;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    fetchGroups();
  }

  // Fetch joined groups from Laravel API.
  Future<void> fetchGroups() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      final response = await http.get(
        Uri.parse('http://10.0.2.2:8000/api/my-groups'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          groups = data['groups'];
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

  // Open Join Group screen and refresh the group list.
  Future<void> joinGroup() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => JoinGroupScreen(token: widget.token),
      ),
    );

    if (result == true) {
      fetchGroups();
    }
  }

  // Open Student Group Dashboard.
  void openGroupDashboard(int index) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentGroupDashboardScreen(
          token: widget.token,
          group: Map<String, dynamic>.from(groups[index]),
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        actions: [
          IconButton(onPressed: fetchGroups, icon: const Icon(Icons.refresh)),
        ],
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'My Joined Groups',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF202B55),
              ),
            ),

            const SizedBox(height: 20),

            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.indigo),
                    )
                  : errorMessage.isNotEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(errorMessage, textAlign: TextAlign.center),
                          const SizedBox(height: 15),
                          ElevatedButton(
                            onPressed: fetchGroups,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  : groups.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.groups_outlined,
                            size: 75,
                            color: Colors.indigo,
                          ),
                          SizedBox(height: 15),
                          Text(
                            'No Groups Joined Yet',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Join a group using the code provided by Admin.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.blueGrey),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: groups.length,
                      itemBuilder: (context, index) {
                        return Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.groups,
                              color: Colors.indigo,
                            ),
                            title: Text(
                              groups[index]['name']?.toString() ?? 'Group Name',
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios),
                            onTap: () {
                              openGroupDashboard(index);
                            },
                          ),
                        );
                      },
                    ),
            ),

            Align(
              alignment: Alignment.center,
              child: ElevatedButton.icon(
                onPressed: joinGroup,
                icon: const Icon(Icons.add),
                label: const Text('Join Group'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

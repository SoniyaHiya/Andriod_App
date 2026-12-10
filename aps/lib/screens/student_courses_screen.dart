import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';

class StudentCoursesScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const StudentCoursesScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<StudentCoursesScreen> createState() => _StudentCoursesScreenState();
}

class _StudentCoursesScreenState extends State<StudentCoursesScreen> {
  List<dynamic> courses = [];
  List<dynamic> coursePdfs = [];

  bool isLoading = true;
  bool isPdfLoading = true;

  final Set<int> downloadingIds = {};

  static const String baseUrl = 'http://10.0.2.2:8000/api';

  String get coursesUrl =>
      '$baseUrl/student/groups/${widget.group['id']}/courses';

  String get coursePdfsUrl =>
      '$baseUrl/student/groups/${widget.group['id']}/course-pdfs';

  Map<String, String> get authHeaders => {
    'Accept': 'application/json',
    'Authorization': 'Bearer ${widget.token}',
  };

  @override
  void initState() {
    super.initState();
    fetchCourses();
    fetchCoursePdfs();
  }

  // Fetch courses.
  Future<void> fetchCourses() async {
    if (mounted) {
      setState(() => isLoading = true);
    }

    try {
      final response = await http.get(
        Uri.parse(coursesUrl),
        headers: authHeaders,
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          courses = data['courses'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
        showMessage(data['message'] ?? 'Failed to load courses.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      showMessage('Could not connect to server.');
    }
  }

  // Fetch standalone Course PDFs.
  Future<void> fetchCoursePdfs() async {
    if (mounted) {
      setState(() => isPdfLoading = true);
    }

    try {
      final response = await http.get(
        Uri.parse(coursePdfsUrl),
        headers: authHeaders,
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          coursePdfs = data is List ? data : (data['course_pdfs'] ?? []);
          isPdfLoading = false;
        });
      } else {
        setState(() => isPdfLoading = false);
        showMessage(data['message'] ?? 'Failed to load Course PDFs.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isPdfLoading = false);
      showMessage('Could not load Course PDFs.');
    }
  }

  // Refresh both sections.
  Future<void> refreshAll() async {
    await Future.wait([fetchCourses(), fetchCoursePdfs()]);
  }

  // Show a message.
  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Download and save PDF to phone.
  Future<void> downloadCoursePdf(Map<String, dynamic> pdf) async {
    final pdfId = int.parse(pdf['id'].toString());

    if (downloadingIds.contains(pdfId)) return;

    setState(() {
      downloadingIds.add(pdfId);
    });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/course-pdfs/$pdfId/download'),
        headers: authHeaders,
      );

      if (response.statusCode == 200) {
        final originalName =
            pdf['file_name']?.toString() ?? 'course_document.pdf';

        final fileName = originalName.toLowerCase().endsWith('.pdf')
            ? originalName
            : '$originalName.pdf';

        final savedPath = await FilePicker.saveFile(
          dialogTitle: 'Save Course PDF',
          fileName: fileName,
          bytes: response.bodyBytes,
        );

        if (!mounted) return;

        if (savedPath != null) {
          showMessage('PDF saved successfully.');
        }
      } else {
        String message = 'Failed to download PDF.';

        try {
          final data = jsonDecode(response.body);
          message = data['message'] ?? message;
        } catch (_) {}

        showMessage(message);
      }
    } catch (e) {
      showMessage('Could not download PDF.');
    } finally {
      if (mounted) {
        setState(() {
          downloadingIds.remove(pdfId);
        });
      }
    }
  }

  // Course PDF Library.
  Widget buildCoursePdfLibrary() {
    return Card(
      color: const Color(0xFF24243A),
      margin: const EdgeInsets.only(bottom: 18),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.picture_as_pdf,
                  color: Colors.deepPurpleAccent,
                  size: 25,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Course PDF Library',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Download Course documents from here.',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 12),

            if (isPdfLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(
                    color: Colors.deepPurpleAccent,
                  ),
                ),
              )
            else if (coursePdfs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Center(
                  child: Text(
                    'No Course PDFs available.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              )
            else
              ...coursePdfs.map((pdf) {
                final pdfId = int.parse(pdf['id'].toString());
                final isDownloading = downloadingIds.contains(pdfId);

                return Card(
                  color: const Color(0xFF393052),
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(
                      Icons.picture_as_pdf,
                      color: Colors.redAccent,
                      size: 30,
                    ),
                    title: Text(
                      pdf['file_name'] ?? 'Course PDF',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: const Text(
                      'PDF Document',
                      style: TextStyle(color: Colors.white70),
                    ),
                    trailing: isDownloading
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.deepPurpleAccent,
                            ),
                          )
                        : IconButton(
                            tooltip: 'Download PDF',
                            onPressed: () => downloadCoursePdf(pdf),
                            icon: const Icon(
                              Icons.download,
                              color: Colors.deepPurpleAccent,
                              size: 27,
                            ),
                          ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  // Course List.
  Widget buildCourseList() {
    if (isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(30),
          child: CircularProgressIndicator(color: Colors.deepPurpleAccent),
        ),
      );
    }

    if (courses.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 30),
        child: Center(
          child: Text(
            'No courses added yet.',
            style: TextStyle(fontSize: 16, color: Colors.white70),
          ),
        ),
      );
    }

    return Column(
      children: courses.map((course) {
        return Card(
          color: const Color(0xFF24243A),
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 3,
          shadowColor: Colors.deepPurpleAccent.withValues(alpha: 0.15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const CircleAvatar(
              backgroundColor: Color(0xFF393052),
              child: Icon(Icons.menu_book, color: Colors.deepPurpleAccent),
            ),
            title: Text(
              '${course['code']} - ${course['name']}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Credit: ${course['credit']}\n'
                'Instructor: ${course['instructor']}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  height: 1.7,
                ),
              ),
            ),
            isThreeLine: true,
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171727),
      appBar: AppBar(
        title: const Text('Courses'),
        backgroundColor: const Color(0xFF24243A),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: refreshAll,
            icon: const Icon(Icons.refresh, color: Colors.deepPurpleAccent),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: Colors.deepPurpleAccent,
        backgroundColor: const Color(0xFF24243A),
        onRefresh: refreshAll,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          children: [
            buildCoursePdfLibrary(),
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Course List',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            buildCourseList(),
          ],
        ),
      ),
    );
  }
}

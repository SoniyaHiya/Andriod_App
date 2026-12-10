import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';

class AdminCoursesScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const AdminCoursesScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<AdminCoursesScreen> createState() => _AdminCoursesScreenState();
}

class _AdminCoursesScreenState extends State<AdminCoursesScreen> {
  List<dynamic> courses = [];
  List<dynamic> coursePdfs = [];

  bool isLoading = true;
  bool isPdfLoading = false;
  bool isUploadingPdf = false;

  static const String baseUrl = 'http://10.0.2.2:8000/api';

  String get coursesUrl =>
      '$baseUrl/admin/groups/${widget.group['id']}/courses';

  String get coursePdfsUrl =>
      '$baseUrl/admin/groups/${widget.group['id']}/course-pdfs';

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

  Future<void> refreshAll() async {
    await Future.wait([fetchCourses(), fetchCoursePdfs()]);
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Add or edit a course.
  void showCourseDialog({Map<String, dynamic>? course}) {
    final codeController = TextEditingController(text: course?['code'] ?? '');

    final nameController = TextEditingController(text: course?['name'] ?? '');

    final creditController = TextEditingController(
      text: course?['credit']?.toString() ?? '',
    );

    final instructorController = TextEditingController(
      text: course?['instructor'] ?? '',
    );

    final isEditing = course != null;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(isEditing ? 'Edit Course' : 'Add Course'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: codeController,
                  decoration: const InputDecoration(
                    labelText: 'Course Code',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Course Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: creditController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Credit',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: instructorController,
                  decoration: const InputDecoration(
                    labelText: 'Instructor',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (codeController.text.trim().isEmpty ||
                    nameController.text.trim().isEmpty ||
                    creditController.text.trim().isEmpty ||
                    instructorController.text.trim().isEmpty) {
                  showMessage('Please fill all fields.');
                  return;
                }

                final credit = double.tryParse(creditController.text.trim());

                if (credit == null || credit < 0 || credit > 99.9) {
                  showMessage('Enter a valid credit value.');
                  return;
                }

                Navigator.pop(dialogContext);

                await saveCourse(
                  course: course,
                  code: codeController.text.trim(),
                  name: nameController.text.trim(),
                  credit: credit,
                  instructor: instructorController.text.trim(),
                );
              },
              child: Text(isEditing ? 'Update' : 'Add'),
            ),
          ],
        );
      },
    );
  }

  // Save a new course or update an existing course.
  Future<void> saveCourse({
    Map<String, dynamic>? course,
    required String code,
    required String name,
    required double credit,
    required String instructor,
  }) async {
    final isEditing = course != null;

    final url = isEditing
        ? '$baseUrl/admin/courses/${course['id']}'
        : '$baseUrl/admin/courses';

    final body = {
      'code': code,
      'name': name,
      'credit': credit,
      'instructor': instructor,
      if (!isEditing) 'group_id': widget.group['id'],
    };

    try {
      final response = isEditing
          ? await http.put(
              Uri.parse(url),
              headers: {...authHeaders, 'Content-Type': 'application/json'},
              body: jsonEncode(body),
            )
          : await http.post(
              Uri.parse(url),
              headers: {...authHeaders, 'Content-Type': 'application/json'},
              body: jsonEncode(body),
            );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        showMessage(data['message'] ?? 'Course saved successfully.');
        fetchCourses();
      } else {
        showMessage(data['message'] ?? 'Failed to save course.');
      }
    } catch (e) {
      showMessage('Could not connect to server.');
    }
  }

  // Delete a course.
  Future<void> deleteCourse(int courseId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/courses/$courseId'),
        headers: authHeaders,
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        showMessage(data['message'] ?? 'Course deleted successfully.');
        fetchCourses();
      } else {
        showMessage(data['message'] ?? 'Failed to delete course.');
      }
    } catch (e) {
      showMessage('Could not connect to server.');
    }
  }

  void confirmDelete(int courseId) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Course'),
          content: const Text('Are you sure you want to delete this course?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                deleteCourse(courseId);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  // Pick a PDF and upload or replace it.
  Future<void> uploadCoursePdf({int? pdfId}) async {
    if (isUploadingPdf) return;

    try {
      final pdf = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (pdf == null) return;

      if (mounted) {
        setState(() => isUploadingPdf = true);
      }

      final isReplacing = pdfId != null;

      final url = isReplacing
          ? '$baseUrl/admin/course-pdfs/$pdfId/replace'
          : coursePdfsUrl;

      final request = http.MultipartRequest('POST', Uri.parse(url));

      request.headers.addAll(authHeaders);

      request.files.add(
        http.MultipartFile(
          'pdf',
          pdf.xFile.openRead(),
          await pdf.xFile.length(),
          filename: pdf.name,
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        showMessage(
          data['message'] ??
              (isReplacing
                  ? 'PDF replaced successfully.'
                  : 'PDF uploaded successfully.'),
        );

        await fetchCoursePdfs();
      } else {
        showMessage(data['message'] ?? 'PDF upload failed.');
      }
    } catch (e) {
      showMessage('Could not upload PDF. Please try again.');
    } finally {
      if (mounted) {
        setState(() => isUploadingPdf = false);
      }
    }
  }

  // Delete only a standalone PDF.
  Future<void> deleteCoursePdf(int pdfId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/course-pdfs/$pdfId'),
        headers: authHeaders,
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        showMessage(data['message'] ?? 'PDF deleted successfully.');
        fetchCoursePdfs();
      } else {
        showMessage(data['message'] ?? 'Failed to delete PDF.');
      }
    } catch (e) {
      showMessage('Could not connect to server.');
    }
  }

  void confirmDeletePdf(int pdfId) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete PDF'),
          content: const Text('Are you sure you want to delete this PDF?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                deleteCoursePdf(pdfId);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  // Course PDF Library section.
  Widget buildCoursePdfLibrary() {
    return Card(
      margin: const EdgeInsets.only(bottom: 18),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Course PDF Library',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                if (isUploadingPdf)
                  const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  ElevatedButton.icon(
                    onPressed: () => uploadCoursePdf(),
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Upload PDF'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo,
                      foregroundColor: Colors.white,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Upload PDFs independently. You do not need to create a Course first.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 12),
            if (isPdfLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (coursePdfs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: Text('No Course PDFs uploaded yet.')),
              )
            else
              ...coursePdfs.map((pdf) {
                final pdfId = int.parse(pdf['id'].toString());

                return Card(
                  elevation: 0,
                  color: Colors.indigo.withValues(alpha: 0.06),
                  child: ListTile(
                    leading: const Icon(
                      Icons.picture_as_pdf,
                      color: Colors.red,
                      size: 32,
                    ),
                    title: Text(
                      pdf['file_name'] ?? 'Course PDF',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: const Text('PDF Document'),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'replace') {
                          uploadCoursePdf(pdfId: pdfId);
                        } else if (value == 'delete') {
                          confirmDeletePdf(pdfId);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'replace',
                          child: Row(
                            children: [
                              Icon(Icons.upload_file),
                              SizedBox(width: 8),
                              Text('Replace PDF'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Delete PDF'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  // Course list section.
  Widget buildCourseList() {
    if (isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(30),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (courses.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 30),
        child: Center(
          child: Text('No courses added yet.', style: TextStyle(fontSize: 16)),
        ),
      );
    }

    return Column(
      children: courses.map((course) {
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.menu_book)),
            title: Text('${course['code']} - ${course['name']}'),
            subtitle: Text(
              'Credit: ${course['credit']}\n'
              'Instructor: ${course['instructor']}',
            ),
            isThreeLine: true,
            trailing: PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  showCourseDialog(course: course);
                } else if (value == 'delete') {
                  confirmDelete(int.parse(course['id'].toString()));
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Courses'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: refreshAll,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: refreshAll,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            buildCoursePdfLibrary(),
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Course List',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            buildCourseList(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showCourseDialog(),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}

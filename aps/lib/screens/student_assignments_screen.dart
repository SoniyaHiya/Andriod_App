import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';

class StudentAssignmentsScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const StudentAssignmentsScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<StudentAssignmentsScreen> createState() =>
      _StudentAssignmentsScreenState();
}

class _StudentAssignmentsScreenState extends State<StudentAssignmentsScreen> {
  static const String baseUrl = 'http://10.0.2.2:8000/api';

  List<dynamic> assignments = [];
  List<dynamic> assignmentPdfs = [];

  bool isLoading = true;
  bool isPdfLoading = true;

  String errorMessage = '';

  final Set<int> downloadingIds = {};
  final Set<int> downloadingLibraryIds = {};

  @override
  void initState() {
    super.initState();
    fetchAllData();
  }

  Future<void> fetchAllData() async {
    await Future.wait([fetchAssignments(), fetchAssignmentPdfs()]);
  }

  // ==========================================
  // Fetch Assignments
  // ==========================================

  Future<void> fetchAssignments() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = '';
      });
    }

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/student/groups/${widget.group['id']}/assignments'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          assignments = data['assignments'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() {
          errorMessage = data['message'] ?? 'Failed to load assignments.';
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Unable to connect to the server.';
        isLoading = false;
      });
    }
  }

  // ==========================================
  // Fetch Standalone Assignment PDF Library
  // ==========================================

  Future<void> fetchAssignmentPdfs() async {
    if (mounted) {
      setState(() {
        isPdfLoading = true;
      });
    }

    try {
      final response = await http.get(
        Uri.parse(
          '$baseUrl/student/groups/${widget.group['id']}/assignment-pdfs',
        ),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          assignmentPdfs = data['assignment_pdfs'] ?? [];
          isPdfLoading = false;
        });
      } else {
        setState(() {
          isPdfLoading = false;
        });

        showMessage(
          data['message'] ?? 'Failed to load Assignment PDF Library.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isPdfLoading = false;
      });

      showMessage('Unable to load Assignment PDF Library.');
    }
  }

  Future<void> refreshAll() async {
    await fetchAllData();
  }

  // ==========================================
  // Format Deadline
  // ==========================================

  String formatDeadline(dynamic deadline) {
    if (deadline == null || deadline.toString().isEmpty) {
      return 'No deadline';
    }

    final date = DateTime.tryParse(deadline.toString());

    if (date == null) {
      return deadline.toString();
    }

    return '${date.day.toString().padLeft(2, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.year}  '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  // ==========================================
  // Download and Save PDF
  // ==========================================

  Future<void> downloadAndSavePdf({
    required int id,
    required String fileName,
    required String url,
    required Set<int> downloadingSet,
    required String dialogTitle,
  }) async {
    if (downloadingSet.contains(id)) return;

    setState(() {
      downloadingSet.add(id);
    });

    try {
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Accept': 'application/pdf',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (response.statusCode == 200) {
        final safeFileName = fileName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');

        final savedPath = await FilePicker.saveFile(
          dialogTitle: dialogTitle,
          fileName: safeFileName.toLowerCase().endsWith('.pdf')
              ? safeFileName
              : '$safeFileName.pdf',
          bytes: response.bodyBytes,
          mimeType: 'application/pdf',
        );

        if (!mounted) return;

        if (savedPath != null) {
          showMessage('PDF saved successfully.');
        } else {
          showMessage('PDF saving cancelled.');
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
      if (mounted) {
        showMessage('Unable to download PDF. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() {
          downloadingSet.remove(id);
        });
      }
    }
  }

  // ==========================================
  // Download Existing Assignment Attached PDF
  // ==========================================

  Future<void> downloadPdf(Map<String, dynamic> assignment) async {
    final id = int.tryParse(assignment['id'].toString());

    if (id == null) {
      showMessage('Invalid assignment ID.');
      return;
    }

    final title = (assignment['title'] ?? 'Assignment').toString();

    await downloadAndSavePdf(
      id: id,
      fileName: title,
      url: '$baseUrl/assignments/$id/pdf',
      downloadingSet: downloadingIds,
      dialogTitle: 'Save Assignment PDF',
    );
  }

  // ==========================================
  // Download Standalone Library PDF
  // ==========================================

  Future<void> downloadLibraryPdf(Map<String, dynamic> pdf) async {
    final id = int.tryParse(pdf['id'].toString());

    if (id == null) {
      showMessage('Invalid PDF ID.');
      return;
    }

    final fileName = (pdf['file_name'] ?? 'Assignment PDF').toString();

    await downloadAndSavePdf(
      id: id,
      fileName: fileName,
      url: '$baseUrl/assignment-pdfs/$id/download',
      downloadingSet: downloadingLibraryIds,
      dialogTitle: 'Save Assignment Library PDF',
    );
  }

  // ==========================================
  // Message
  // ==========================================

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF24243A),
      ),
    );
  }

  // ==========================================
  // Standalone Assignment PDF Library Section
  // ==========================================

  Widget assignmentPdfLibrarySection() {
    return Card(
      color: const Color(0xFF24243A),
      margin: const EdgeInsets.only(bottom: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.library_books,
                  color: Colors.deepPurpleAccent,
                  size: 26,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Assignment PDF Library',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: fetchAssignmentPdfs,
                  icon: const Icon(Icons.refresh, color: Colors.white70),
                  tooltip: 'Refresh Library',
                ),
              ],
            ),

            const SizedBox(height: 6),

            const Text(
              'Download and save Assignment PDF files.',
              style: TextStyle(color: Colors.white60, fontSize: 13),
            ),

            const SizedBox(height: 14),

            if (isPdfLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(
                    color: Colors.deepPurpleAccent,
                  ),
                ),
              )
            else if (assignmentPdfs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Center(
                  child: Text(
                    'No Assignment PDFs available.',
                    style: TextStyle(color: Colors.white60),
                  ),
                ),
              )
            else
              ...assignmentPdfs.map(
                (item) => assignmentPdfCard(item as Map<String, dynamic>),
              ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // Assignment PDF Library Card
  // ==========================================

  Widget assignmentPdfCard(Map<String, dynamic> pdf) {
    final id = int.tryParse(pdf['id'].toString()) ?? -1;

    final fileName = (pdf['file_name'] ?? 'Assignment PDF').toString();

    final isDownloading = downloadingLibraryIds.contains(id);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF171727),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          const Icon(Icons.picture_as_pdf, color: Colors.redAccent, size: 28),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              fileName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          const SizedBox(width: 8),

          if (isDownloading)
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.deepPurpleAccent,
              ),
            )
          else
            ElevatedButton.icon(
              onPressed: () => downloadLibraryPdf(pdf),
              icon: const Icon(Icons.download, size: 17),
              label: const Text('Save'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurpleAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ==========================================
  // Existing Assignment Card
  // ==========================================

  Widget assignmentCard(Map<String, dynamic> assignment) {
    final course = assignment['course'] ?? {};
    final deadline = assignment['deadline'];

    final hasPdf =
        assignment['pdf_path'] != null &&
        assignment['pdf_path'].toString().isNotEmpty;

    final id = int.tryParse(assignment['id'].toString()) ?? -1;

    final isDownloading = downloadingIds.contains(id);

    return Card(
      color: const Color(0xFF24243A),
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              assignment['title'] ?? 'Assignment',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              '${course['course_code'] ?? ''} - ${course['course_name'] ?? 'Course'}',
              style: const TextStyle(
                color: Colors.deepPurpleAccent,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              assignment['description'] ?? '',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                const Icon(
                  Icons.calendar_month,
                  color: Colors.orangeAccent,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Deadline: ${formatDeadline(deadline)}',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ),
              ],
            ),

            if (assignment['attachment'] != null &&
                assignment['attachment'].toString().isNotEmpty) ...[
              const SizedBox(height: 12),

              Row(
                children: [
                  const Icon(
                    Icons.attach_file,
                    color: Colors.deepPurpleAccent,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      assignment['attachment'].toString(),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ],

            if (hasPdf) ...[
              const SizedBox(height: 16),

              const Divider(color: Colors.white24),

              const SizedBox(height: 8),

              Row(
                children: [
                  const Icon(
                    Icons.picture_as_pdf,
                    color: Colors.redAccent,
                    size: 24,
                  ),

                  const SizedBox(width: 8),

                  const Expanded(
                    child: Text(
                      'PDF Attached',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  if (isDownloading)
                    const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.deepPurpleAccent,
                      ),
                    )
                  else
                    ElevatedButton.icon(
                      onPressed: () => downloadPdf(assignment),
                      icon: const Icon(Icons.download, size: 18),
                      label: const Text('Save PDF'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurpleAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==========================================
  // Build Screen
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171727),

      appBar: AppBar(
        title: const Text('Assignments'),
        backgroundColor: const Color(0xFF24243A),
        foregroundColor: Colors.white,
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.deepPurpleAccent),
            )
          : errorMessage.isNotEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      errorMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: fetchAllData,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: refreshAll,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  assignmentPdfLibrarySection(),

                  const Text(
                    'Assignment List',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 14),

                  if (assignments.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 35),
                      child: Center(
                        child: Text(
                          'No assignments available.',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ),
                    )
                  else
                    ...assignments.map(
                      (item) => assignmentCard(item as Map<String, dynamic>),
                    ),
                ],
              ),
            ),
    );
  }
}

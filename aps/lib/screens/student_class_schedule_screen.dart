import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';

class StudentClassScheduleScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const StudentClassScheduleScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<StudentClassScheduleScreen> createState() =>
      _StudentClassScheduleScreenState();
}

class _StudentClassScheduleScreenState
    extends State<StudentClassScheduleScreen> {
  List<dynamic> routines = [];
  List<dynamic> routinePdfs = [];

  bool isLoading = true;
  bool isPdfLibraryLoading = true;

  final Set<dynamic> downloadingIds = {};
  final List<String> days = [
    'Saturday',
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
  ];

  final String baseUrl = 'http://10.0.2.2:8000/api';

  // Fetch class schedules and standalone PDF library.
  Future<void> fetchRoutines() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      isPdfLibraryLoading = true;
    });

    await Future.wait([fetchClassSchedules(), fetchRoutinePdfs()]);
  }

  // Fetch existing class schedules.
  Future<void> fetchClassSchedules() async {
    try {
      final response = await http.get(
        Uri.parse(
          '$baseUrl/student/groups/${widget.group['id']}/class-routines',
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
          routines = data['class_routines'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });

        showMessage(data['message'] ?? 'Failed to load class schedules.');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      showMessage('Could not load class schedules.');
    }
  }

  // Fetch standalone Class Schedule PDF Library.
  Future<void> fetchRoutinePdfs() async {
    try {
      final response = await http.get(
        Uri.parse(
          '$baseUrl/student/groups/${widget.group['id']}/class-routine-pdfs',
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
          routinePdfs = data['class_routine_pdfs'] ?? [];
          isPdfLibraryLoading = false;
        });
      } else {
        setState(() {
          isPdfLibraryLoading = false;
        });

        showMessage(data['message'] ?? 'Failed to load PDF Library.');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isPdfLibraryLoading = false;
      });

      showMessage('Could not load PDF Library.');
    }
  }

  @override
  void initState() {
    super.initState();
    fetchRoutines();
  }

  // Show message.
  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Download and save existing attached PDF.
  Future<void> downloadPdf(Map<String, dynamic> routine) async {
    final routineId = routine['id'];
    final downloadKey = 'routine_$routineId';

    await downloadAndSavePdf(
      id: routineId,
      downloadKey: downloadKey,
      url: '$baseUrl/class-routines/$routineId/pdf',
      fallbackName:
          '${routine['course_code'] ?? 'class_schedule'}_class_schedule.pdf',
      title: 'Save Class Schedule PDF',
      existingPath: routine['pdf_path'],
    );
  }

  // Download and save standalone PDF.
  Future<void> downloadLibraryPdf(Map<String, dynamic> pdf) async {
    final pdfId = pdf['id'];

    await downloadAndSavePdf(
      id: pdfId,
      downloadKey: 'library_$pdfId',
      url: '$baseUrl/class-routine-pdfs/$pdfId/download',
      fallbackName: pdf['file_name'] ?? 'class_schedule.pdf',
      title: 'Save Class Schedule PDF',
    );
  }

  // Common PDF download and save method.
  Future<void> downloadAndSavePdf({
    required dynamic id,
    required String downloadKey,
    required String url,
    required String fallbackName,
    required String title,
    dynamic existingPath,
  }) async {
    setState(() {
      downloadingIds.add(downloadKey);
    });

    try {
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Accept': 'application/pdf',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        String fileName = fallbackName;

        if (existingPath != null && existingPath.toString().isNotEmpty) {
          fileName = existingPath.toString().split('/').last;
        }

        final savedFile = await FilePicker.saveFile(
          dialogTitle: title,
          fileName: fileName,
          bytes: response.bodyBytes,
        );

        if (!mounted) return;

        if (savedFile != null) {
          showMessage('PDF saved successfully.');
        } else {
          showMessage('PDF save cancelled.');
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
      if (!mounted) return;
      showMessage('Could not download PDF. Please try again.');
    } finally {
      if (mounted) {
        setState(() {
          downloadingIds.remove(downloadKey);
        });
      }
    }
  }

  // Existing class schedule card.
  Widget routineCard(Map<String, dynamic> routine) {
    final hasPdf =
        (routine['pdf_path'] != null &&
            routine['pdf_path'].toString().isNotEmpty) ||
        (routine['pdf_url'] != null &&
            routine['pdf_url'].toString().isNotEmpty);

    final isDownloading = downloadingIds.contains('routine_${routine['id']}');

    return Card(
      color: const Color(0xFF24243A),
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 3,
      shadowColor: Colors.deepPurpleAccent.withValues(alpha: 0.15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFF393052),
                  child: Icon(
                    Icons.calendar_month,
                    color: Colors.deepPurpleAccent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${routine['course_code']} - ${routine['course_name']}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${routine['day']}\n'
              '${routine['start_time']} - ${routine['end_time']}\n'
              'Room: ${routine['room'] ?? 'Not assigned'}\n'
              'Instructor: ${routine['instructor'] ?? 'Not assigned'}',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                height: 1.7,
              ),
            ),
            if (hasPdf) ...[
              const SizedBox(height: 14),
              const Divider(color: Colors.white12),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: isDownloading ? null : () => downloadPdf(routine),
                  icon: isDownloading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.deepPurpleAccent,
                          ),
                        )
                      : const Icon(Icons.download),
                  label: Text(
                    isDownloading ? 'Downloading...' : 'Download / Save PDF',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.deepPurpleAccent,
                    side: const BorderSide(color: Colors.deepPurpleAccent),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Standalone PDF library card.
  Widget routinePdfCard(Map<String, dynamic> pdf) {
    final pdfId = pdf['id'];
    final isDownloading = downloadingIds.contains('library_$pdfId');

    return Card(
      color: const Color(0xFF24243A),
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const CircleAvatar(
              backgroundColor: Color(0xFF393052),
              child: Icon(Icons.picture_as_pdf, color: Colors.redAccent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                pdf['file_name'] ?? 'Class Schedule PDF',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Download / Save PDF',
              onPressed: isDownloading
                  ? null
                  : () => downloadLibraryPdf(Map<String, dynamic>.from(pdf)),
              icon: isDownloading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.deepPurpleAccent,
                      ),
                    )
                  : const Icon(Icons.download, color: Colors.deepPurpleAccent),
            ),
          ],
        ),
      ),
    );
  }

  // Standalone PDF library section.
  Widget pdfLibrarySection() {
    return Card(
      color: const Color(0xFF24243A),
      margin: const EdgeInsets.only(bottom: 18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.library_books,
                  color: Colors.deepPurpleAccent,
                  size: 25,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Class Schedule PDF Library',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Download class schedule documents uploaded by Admin.',
              style: TextStyle(color: Colors.white60, fontSize: 12),
            ),
            const SizedBox(height: 14),
            if (isPdfLibraryLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(15),
                  child: CircularProgressIndicator(
                    color: Colors.deepPurpleAccent,
                  ),
                ),
              )
            else if (routinePdfs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 15),
                child: Center(
                  child: Text(
                    'No PDFs available in the library.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              )
            else
              ...routinePdfs.map(
                (pdf) => routinePdfCard(Map<String, dynamic>.from(pdf)),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171727),
      appBar: AppBar(
        title: const Text('Class Schedule'),
        backgroundColor: const Color(0xFF24243A),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: fetchRoutines,
            icon: const Icon(Icons.refresh, color: Colors.deepPurpleAccent),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: Colors.deepPurpleAccent,
        backgroundColor: const Color(0xFF24243A),
        onRefresh: fetchRoutines,
        child: isLoading
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 250),
                  Center(
                    child: CircularProgressIndicator(
                      color: Colors.deepPurpleAccent,
                    ),
                  ),
                ],
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                children: [
                  pdfLibrarySection(),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Class Schedules',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  if (routines.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 45),
                      child: Center(
                        child: Text(
                          'No class schedules added yet.',
                          style: TextStyle(fontSize: 16, color: Colors.white70),
                        ),
                      ),
                    )
                  else
                    ...routines.map(
                      (routine) =>
                          routineCard(Map<String, dynamic>.from(routine)),
                    ),
                ],
              ),
      ),
    );
  }
}

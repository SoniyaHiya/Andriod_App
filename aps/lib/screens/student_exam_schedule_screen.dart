import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';

class StudentExamScheduleScreen extends StatefulWidget {
  final Map<String, dynamic> group;
  final String token;

  const StudentExamScheduleScreen({
    super.key,
    required this.group,
    required this.token,
  });

  @override
  State<StudentExamScheduleScreen> createState() =>
      _StudentExamScheduleScreenState();
}

class _StudentExamScheduleScreenState extends State<StudentExamScheduleScreen> {
  List<dynamic> examSchedules = [];
  List<dynamic> examSchedulePdfs = [];

  bool isLoading = true;
  bool isPdfLoading = true;

  final Set<int> downloadingExams = {};
  final Set<int> downloadingLibraryPdfs = {};

  // Fetch Exam Schedules.
  Future<void> fetchExamSchedules() async {
    try {
      final response = await http.get(
        Uri.parse(
          'http://10.0.2.2:8000/api/student/groups/${widget.group['id']}/exam-schedules',
        ),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          if (data is List) {
            examSchedules = data;
          } else {
            examSchedules = data['exam_schedules'] ?? data['data'] ?? [];
          }

          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load exam schedules.')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to connect to server.')),
      );
    }
  }

  // Fetch Standalone Exam Schedule PDF Library.
  Future<void> fetchExamSchedulePdfs() async {
    try {
      final response = await http.get(
        Uri.parse(
          'http://10.0.2.2:8000/api/student/groups/${widget.group['id']}/exam-schedule-pdfs',
        ),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          if (data is List) {
            examSchedulePdfs = data;
          } else {
            examSchedulePdfs = data['exam_schedule_pdfs'] ?? data['data'] ?? [];
          }

          isPdfLoading = false;
        });
      } else {
        setState(() {
          isPdfLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to load Exam Schedule PDF Library.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isPdfLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load PDF Library.')),
      );
    }
  }

  // Refresh both sections.
  Future<void> refreshAll() async {
    await Future.wait([fetchExamSchedules(), fetchExamSchedulePdfs()]);
  }

  // Download and save attached Exam PDF.
  Future<void> downloadPdf(dynamic exam) async {
    final examId = int.tryParse(exam['id'].toString());

    if (examId == null) return;
    if (downloadingExams.contains(examId)) return;

    setState(() {
      downloadingExams.add(examId);
    });

    try {
      final response = await http.get(
        Uri.parse('http://10.0.2.2:8000/api/exam-schedules/$examId/pdf'),
        headers: {
          'Accept': 'application/pdf',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final savedPath = await FilePicker.saveFile(
          dialogTitle: 'Save Exam Schedule PDF',
          fileName: 'exam_schedule_$examId.pdf',
          bytes: response.bodyBytes,
          mimeType: 'application/pdf',
        );

        if (!mounted) return;

        if (savedPath != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('PDF saved successfully.')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to download PDF.')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Unable to download PDF.')));
    } finally {
      if (mounted) {
        setState(() {
          downloadingExams.remove(examId);
        });
      }
    }
  }

  // Download and save standalone Library PDF.
  Future<void> downloadLibraryPdf(dynamic pdf) async {
    final pdfId = int.tryParse(pdf['id'].toString());

    if (pdfId == null) return;
    if (downloadingLibraryPdfs.contains(pdfId)) return;

    setState(() {
      downloadingLibraryPdfs.add(pdfId);
    });

    try {
      final response = await http.get(
        Uri.parse(
          'http://10.0.2.2:8000/api/exam-schedule-pdfs/$pdfId/download',
        ),
        headers: {
          'Accept': 'application/pdf',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final originalName =
            pdf['file_name']?.toString() ?? 'exam_schedule.pdf';

        final savedPath = await FilePicker.saveFile(
          dialogTitle: 'Save Exam Schedule PDF',
          fileName: originalName,
          bytes: response.bodyBytes,
          mimeType: 'application/pdf',
        );

        if (!mounted) return;

        if (savedPath != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('PDF saved successfully.')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to download Library PDF.')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Unable to download PDF.')));
    } finally {
      if (mounted) {
        setState(() {
          downloadingLibraryPdfs.remove(pdfId);
        });
      }
    }
  }

  // Format exam date.
  String formatDate(dynamic date) {
    if (date == null) return 'Not specified';

    try {
      final parsedDate = DateTime.parse(date.toString());

      return '${parsedDate.day.toString().padLeft(2, '0')}-'
          '${parsedDate.month.toString().padLeft(2, '0')}-'
          '${parsedDate.year}';
    } catch (e) {
      return date.toString();
    }
  }

  // Display exam information.
  Widget detailRow(String title, dynamic value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.deepPurpleAccent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: '$title: ',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextSpan(
                    text: value?.toString().isNotEmpty == true
                        ? value.toString()
                        : 'Not specified',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Standalone PDF Library section.
  Widget buildPdfLibrary() {
    return Card(
      color: const Color(0xFF24243A),
      margin: const EdgeInsets.only(bottom: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(18),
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
                    'Exam Schedule PDF Library',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            if (isPdfLoading)
              const Center(
                child: CircularProgressIndicator(
                  color: Colors.deepPurpleAccent,
                ),
              )
            else if (examSchedulePdfs.isEmpty)
              const Text(
                'No PDFs available in the library.',
                style: TextStyle(color: Colors.white70),
              )
            else
              ...examSchedulePdfs.map((pdf) {
                final pdfId = int.tryParse(pdf['id'].toString()) ?? -1;
                final isDownloading = downloadingLibraryPdfs.contains(pdfId);

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF30304A),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.picture_as_pdf,
                        color: Colors.redAccent,
                        size: 28,
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Text(
                          pdf['file_name']?.toString() ?? 'Exam Schedule PDF',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),

                      IconButton(
                        tooltip: 'Save PDF',
                        onPressed: isDownloading
                            ? null
                            : () => downloadLibraryPdf(pdf),
                        icon: isDownloading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.deepPurpleAccent,
                                ),
                              )
                            : const Icon(
                                Icons.download,
                                color: Colors.deepPurpleAccent,
                              ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    fetchExamSchedules();
    fetchExamSchedulePdfs();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171727),

      appBar: AppBar(
        title: const Text('Exam Schedule'),
        backgroundColor: const Color(0xFF24243A),
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: refreshAll, icon: const Icon(Icons.refresh)),
        ],
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.deepPurpleAccent),
            )
          : RefreshIndicator(
              color: Colors.deepPurpleAccent,
              onRefresh: refreshAll,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Standalone PDF Library.
                  buildPdfLibrary(),

                  // Exam Schedule heading.
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Exam Schedules',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  if (examSchedules.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 30),
                      child: Center(
                        child: Text(
                          'No exam schedules available.',
                          style: TextStyle(color: Colors.white70, fontSize: 16),
                        ),
                      ),
                    ),

                  ...examSchedules.map((exam) {
                    final examId = int.tryParse(exam['id'].toString()) ?? -1;

                    final hasPdf =
                        exam['pdf_url'] != null &&
                        exam['pdf_url'].toString().isNotEmpty;

                    final isDownloading = downloadingExams.contains(examId);

                    return Card(
                      color: const Color(0xFF24243A),
                      margin: const EdgeInsets.only(bottom: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              exam['exam_name']?.toString() ?? 'Exam Name',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            const SizedBox(height: 15),

                            detailRow(
                              'Date',
                              formatDate(exam['date']),
                              Icons.calendar_today,
                            ),

                            detailRow('Time', exam['time'], Icons.access_time),

                            detailRow('Room', exam['room'], Icons.room),

                            if (exam['details'] != null &&
                                exam['details'].toString().isNotEmpty)
                              detailRow(
                                'Details',
                                exam['details'],
                                Icons.info_outline,
                              ),

                            if (hasPdf) ...[
                              const SizedBox(height: 15),

                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: isDownloading
                                      ? null
                                      : () => downloadPdf(exam),
                                  icon: isDownloading
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(Icons.download),
                                  label: Text(
                                    isDownloading
                                        ? 'Downloading...'
                                        : 'Download PDF',
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.deepPurpleAccent,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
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
                  }),
                ],
              ),
            ),
    );
  }
}

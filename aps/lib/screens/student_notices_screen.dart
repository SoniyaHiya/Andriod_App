import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';

class StudentNoticesScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const StudentNoticesScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<StudentNoticesScreen> createState() => _StudentNoticesScreenState();
}

class _StudentNoticesScreenState extends State<StudentNoticesScreen> {
  List<dynamic> notices = [];
  List<dynamic> noticePdfs = [];

  bool isLoading = true;
  bool isPdfLoading = true;

  String errorMessage = '';
  String pdfErrorMessage = '';

  final String baseUrl = 'http://10.0.2.2:8000/api';

  final Set<int> downloadingNotices = {};
  final Set<int> downloadingLibraryPdfs = {};

  @override
  void initState() {
    super.initState();
    fetchNotices();
    fetchNoticePdfs();
  }

  // Fetch regular notices.
  Future<void> fetchNotices() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/student/groups/${widget.group['id']}/notices'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          notices = data['notices'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() {
          errorMessage = data['message'] ?? 'Failed to load notices.';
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

  // Fetch standalone Notice PDF Library.
  Future<void> fetchNoticePdfs() async {
    if (!mounted) return;

    setState(() {
      isPdfLoading = true;
      pdfErrorMessage = '';
    });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/student/groups/${widget.group['id']}/notice-pdfs'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          noticePdfs = data['notice_pdfs'] ?? [];
          isPdfLoading = false;
        });
      } else {
        setState(() {
          pdfErrorMessage =
              data['message'] ?? 'Failed to load Notice PDF Library.';
          isPdfLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        pdfErrorMessage = 'Unable to load Notice PDF Library.';
        isPdfLoading = false;
      });
    }
  }

  Future<void> refreshAll() async {
    await Future.wait([fetchNotices(), fetchNoticePdfs()]);
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String formatDate(dynamic dateValue) {
    if (dateValue == null || dateValue.toString().isEmpty) {
      return 'Date not available';
    }

    final date = DateTime.tryParse(dateValue.toString());

    if (date == null) {
      return dateValue.toString();
    }

    return '${date.day.toString().padLeft(2, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.year}';
  }

  String safeFileName(String name) {
    return name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
  }

  // Download PDF attached to an individual notice.
  Future<void> downloadPdf(Map<String, dynamic> notice) async {
    final int noticeId = int.parse(notice['id'].toString());

    if (downloadingNotices.contains(noticeId)) return;

    setState(() {
      downloadingNotices.add(noticeId);
    });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/notices/$noticeId/pdf'),
        headers: {
          'Accept': 'application/pdf',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        if (response.bodyBytes.isEmpty) {
          showMessage('PDF file is empty.');
          return;
        }

        String title = safeFileName((notice['title'] ?? 'Notice').toString());

        if (title.isEmpty) {
          title = 'Notice';
        }

        final fileName = '${title}_$noticeId.pdf';

        final savedUri = await FilePicker.saveFile(
          dialogTitle: 'Save Notice PDF',
          fileName: fileName,
          bytes: response.bodyBytes,
          mimeType: 'application/pdf',
        );

        if (!mounted) return;

        if (savedUri != null) {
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
      debugPrint('Notice PDF download error: $e');

      if (mounted) {
        showMessage('Unable to download PDF.');
      }
    } finally {
      if (mounted) {
        setState(() {
          downloadingNotices.remove(noticeId);
        });
      }
    }
  }

  // Download a standalone PDF from Notice PDF Library.
  Future<void> downloadLibraryPdf(Map<String, dynamic> pdf) async {
    final int pdfId = int.parse(pdf['id'].toString());

    if (downloadingLibraryPdfs.contains(pdfId)) return;

    setState(() {
      downloadingLibraryPdfs.add(pdfId);
    });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/notice-pdfs/$pdfId/download'),
        headers: {
          'Accept': 'application/pdf',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        if (response.bodyBytes.isEmpty) {
          showMessage('PDF file is empty.');
          return;
        }

        String fileName = safeFileName(
          (pdf['file_name'] ?? 'Notice_Document.pdf').toString(),
        );

        if (fileName.isEmpty) {
          fileName = 'Notice_Document.pdf';
        }

        if (!fileName.toLowerCase().endsWith('.pdf')) {
          fileName = '$fileName.pdf';
        }

        final savedUri = await FilePicker.saveFile(
          dialogTitle: 'Save Notice Library PDF',
          fileName: fileName,
          bytes: response.bodyBytes,
          mimeType: 'application/pdf',
        );

        if (!mounted) return;

        if (savedUri != null) {
          showMessage('Notice PDF saved successfully.');
        } else {
          showMessage('PDF saving cancelled.');
        }
      } else {
        String message = 'Failed to download Notice PDF.';

        try {
          final data = jsonDecode(response.body);
          message = data['message'] ?? message;
        } catch (_) {}

        showMessage(message);
      }
    } catch (e) {
      debugPrint('Notice Library PDF download error: $e');

      if (mounted) {
        showMessage('Unable to download Notice PDF.');
      }
    } finally {
      if (mounted) {
        setState(() {
          downloadingLibraryPdfs.remove(pdfId);
        });
      }
    }
  }

  // Individual notice card.
  Widget noticeCard(Map<String, dynamic> notice) {
    final bool hasPdf =
        notice['pdf_path'] != null && notice['pdf_path'].toString().isNotEmpty;

    final int noticeId = int.parse(notice['id'].toString());

    final bool isDownloading = downloadingNotices.contains(noticeId);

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
              notice['title'] ?? 'Notice',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              notice['description'] ?? '',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(
                  Icons.calendar_month,
                  color: Colors.deepPurpleAccent,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Date: ${formatDate(notice['date'])}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (hasPdf)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF30304A),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.picture_as_pdf,
                      color: Colors.redAccent,
                      size: 25,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'PDF Attachment',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (isDownloading)
                      const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.deepPurpleAccent,
                        ),
                      )
                    else
                      IconButton(
                        onPressed: () => downloadPdf(notice),
                        icon: const Icon(
                          Icons.download,
                          color: Colors.deepPurpleAccent,
                        ),
                        tooltip: 'Download PDF',
                      ),
                  ],
                ),
              )
            else
              const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.white54, size: 18),
                  SizedBox(width: 8),
                  Text(
                    'No PDF attached',
                    style: TextStyle(color: Colors.white54),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // Standalone Notice PDF Library card.
  Widget noticePdfCard(Map<String, dynamic> pdf) {
    final int pdfId = int.parse(pdf['id'].toString());

    final bool isDownloading = downloadingLibraryPdfs.contains(pdfId);

    return Card(
      color: const Color(0xFF24243A),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            const Icon(Icons.picture_as_pdf, color: Colors.redAccent, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                pdf['file_name'] ?? 'Notice PDF',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
            if (isDownloading)
              const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.deepPurpleAccent,
                ),
              )
            else
              IconButton(
                onPressed: () => downloadLibraryPdf(pdf),
                icon: const Icon(
                  Icons.download,
                  color: Colors.deepPurpleAccent,
                ),
                tooltip: 'Download PDF',
              ),
          ],
        ),
      ),
    );
  }

  // Notice PDF Library section.
  Widget noticePdfLibrarySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.library_books, color: Colors.deepPurpleAccent, size: 24),
            SizedBox(width: 10),
            Text(
              'Notice PDF Library',
              style: TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (isPdfLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: CircularProgressIndicator(color: Colors.deepPurpleAccent),
            ),
          )
        else if (pdfErrorMessage.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF24243A),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  pdfErrorMessage,
                  style: const TextStyle(color: Colors.white70),
                  textAlign: TextAlign.center,
                ),
                TextButton(
                  onPressed: fetchNoticePdfs,
                  child: const Text('Retry'),
                ),
              ],
            ),
          )
        else if (noticePdfs.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF24243A),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'No PDFs available in the library.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54),
            ),
          )
        else
          ...noticePdfs.map(
            (pdf) => noticePdfCard(pdf as Map<String, dynamic>),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171727),
      appBar: AppBar(
        title: const Text('Notices'),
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
                      onPressed: fetchNotices,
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
                  noticePdfLibrarySection(),

                  const SizedBox(height: 24),

                  const Text(
                    'Notices',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 12),

                  if (notices.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF24243A),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'No notices available.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70),
                      ),
                    )
                  else
                    ...notices.map(
                      (notice) => noticeCard(notice as Map<String, dynamic>),
                    ),
                ],
              ),
            ),
    );
  }
}

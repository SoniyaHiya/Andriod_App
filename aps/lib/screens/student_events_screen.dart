import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';

class StudentEventsScreen extends StatefulWidget {
  final Map<String, dynamic> group;
  final String token;

  const StudentEventsScreen({
    super.key,
    required this.group,
    required this.token,
  });

  @override
  State<StudentEventsScreen> createState() => _StudentEventsScreenState();
}

class _StudentEventsScreenState extends State<StudentEventsScreen> {
  final String baseUrl = 'http://10.0.2.2:8000/api';

  List events = [];
  List eventPdfs = [];

  bool isLoading = true;
  bool isPdfLoading = true;

  final Set<String> downloadingIds = {};

  final Color backgroundColor = const Color(0xFF171727);
  final Color cardColor = const Color(0xFF24243A);
  final Color accentColor = Colors.deepPurpleAccent;

  String get groupId => widget.group['id'].toString();

  Map<String, String> get authHeaders => {
    'Accept': 'application/json',
    'Authorization': 'Bearer ${widget.token}',
  };

  @override
  void initState() {
    super.initState();
    fetchEvents();
    fetchEventPdfs();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // ==========================================
  // FETCH EVENTS
  // ==========================================

  Future<void> fetchEvents() async {
    if (mounted) {
      setState(() => isLoading = true);
    }

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/student/groups/$groupId/events'),
        headers: authHeaders,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          events = data is List ? data : (data['events'] ?? []);
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
        showMessage('Failed to load events: ${response.statusCode}');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);
      showMessage('Unable to connect to server.');
    }
  }

  // ==========================================
  // FETCH STANDALONE PDF LIBRARY
  // ==========================================

  Future<void> fetchEventPdfs() async {
    if (mounted) {
      setState(() => isPdfLoading = true);
    }

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/student/groups/$groupId/event-pdfs'),
        headers: authHeaders,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          eventPdfs = data is List ? data : (data['pdfs'] ?? []);
          isPdfLoading = false;
        });
      } else {
        setState(() => isPdfLoading = false);
        showMessage('Failed to load PDF library.');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => isPdfLoading = false);
      showMessage('Unable to load PDF library.');
    }
  }

  // ==========================================
  // FORMAT DATE
  // ==========================================

  String formatDate(dynamic date) {
    if (date == null || date.toString().isEmpty) {
      return 'Not specified';
    }

    try {
      final parsedDate = DateTime.parse(date.toString());

      return '${parsedDate.day.toString().padLeft(2, '0')}-'
          '${parsedDate.month.toString().padLeft(2, '0')}-'
          '${parsedDate.year}';
    } catch (e) {
      return date.toString();
    }
  }

  // ==========================================
  // DETAIL ROW
  // ==========================================

  Widget detailRow(String title, dynamic value, IconData icon) {
    if (value == null || value.toString().trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accentColor, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 3),
                Text(
                  value.toString(),
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // DOWNLOAD AND SAVE PDF
  // ==========================================

  Future<void> downloadPdf({
    required dynamic id,
    required String fileName,
    required String endpoint,
  }) async {
    final downloadId = id.toString();

    if (downloadingIds.contains(downloadId)) return;

    try {
      setState(() => downloadingIds.add(downloadId));

      final response = await http.get(
        Uri.parse('$baseUrl$endpoint'),
        headers: authHeaders,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final safeFileName = fileName.toLowerCase().endsWith('.pdf')
            ? fileName
            : '$fileName.pdf';

        final savedPath = await FilePicker.saveFile(
          dialogTitle: 'Save PDF',
          fileName: safeFileName,
          bytes: response.bodyBytes,
        );

        if (!mounted) return;

        if (savedPath != null) {
          showMessage('PDF saved successfully.');
        } else {
          showMessage('PDF save cancelled.');
        }
      } else {
        showMessage('PDF download failed: ${response.statusCode}');
      }
    } catch (e) {
      showMessage('Unable to download PDF: $e');
    } finally {
      if (mounted) {
        setState(() => downloadingIds.remove(downloadId));
      }
    }
  }

  // ==========================================
  // STANDALONE PDF LIBRARY
  // ==========================================

  Widget buildPdfLibrary() {
    return Card(
      color: cardColor,
      margin: const EdgeInsets.only(bottom: 18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.folder_open, color: accentColor, size: 25),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Event PDF Library',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: fetchEventPdfs,
                  icon: const Icon(Icons.refresh, color: Colors.white70),
                  tooltip: 'Refresh PDFs',
                ),
              ],
            ),
            const SizedBox(height: 5),
            const Text(
              'Download PDFs uploaded by your Group Admin.',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const Divider(color: Colors.white24, height: 25),

            if (isPdfLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(
                    color: Colors.deepPurpleAccent,
                  ),
                ),
              )
            else if (eventPdfs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(
                  child: Text(
                    'No PDFs available.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              )
            else
              ...eventPdfs.map((pdf) {
                final id = pdf['id'];
                final downloadId = 'standalone_$id';

                final isDownloading = downloadingIds.contains(downloadId);

                final fileName = pdf['file_name'] ?? 'Event Document.pdf';

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: backgroundColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.picture_as_pdf,
                        color: Colors.redAccent,
                        size: 30,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          fileName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Download PDF',
                        onPressed: isDownloading
                            ? null
                            : () => downloadPdf(
                                id: downloadId,
                                fileName: fileName,
                                endpoint: '/event-pdfs/$id/download',
                              ),
                        icon: isDownloading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.deepPurpleAccent,
                                ),
                              )
                            : Icon(Icons.download, color: accentColor),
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

  // ==========================================
  // EVENT CARD
  // ==========================================

  Widget eventCard(Map<String, dynamic> event) {
    final hasPdf =
        event['pdf_url'] != null && event['pdf_url'].toString().isNotEmpty;

    final eventId = event['id'];
    final fileName =
        event['pdf_name'] ?? '${event['title'] ?? 'Event'}_document.pdf';

    final downloadId = 'event_$eventId';

    final isDownloading = downloadingIds.contains(downloadId);

    return Card(
      color: cardColor,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.event, color: accentColor, size: 25),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    event['title'] ?? 'Untitled Event',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            if (event['description'] != null &&
                event['description'].toString().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                event['description'].toString(),
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],

            detailRow('Date', formatDate(event['date']), Icons.calendar_month),
            detailRow('Time', event['time'], Icons.access_time),
            detailRow('Venue', event['venue'], Icons.location_on),

            if (hasPdf) ...[
              const Divider(color: Colors.white24, height: 25),
              Row(
                children: [
                  const Icon(Icons.picture_as_pdf, color: Colors.redAccent),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'PDF Attached',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Download PDF',
                    onPressed: isDownloading
                        ? null
                        : () => downloadPdf(
                            id: downloadId,
                            fileName: fileName,
                            endpoint: '/events/$eventId/pdf',
                          ),
                    icon: isDownloading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.deepPurpleAccent,
                            ),
                          )
                        : Icon(Icons.download, color: accentColor),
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
  // MAIN UI
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'Events',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: cardColor,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            onPressed: () async {
              await Future.wait([fetchEvents(), fetchEventPdfs()]);
            },
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([fetchEvents(), fetchEventPdfs()]);
        },
        color: accentColor,
        backgroundColor: cardColor,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            buildPdfLibrary(),

            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Events',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            if (isLoading)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(
                  child: CircularProgressIndicator(
                    color: Colors.deepPurpleAccent,
                  ),
                ),
              )
            else if (events.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'No events available.',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                ),
              )
            else
              ...events.map(
                (event) => eventCard(Map<String, dynamic>.from(event)),
              ),
          ],
        ),
      ),
    );
  }
}

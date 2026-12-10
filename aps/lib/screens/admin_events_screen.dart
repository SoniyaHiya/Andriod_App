import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';

class AdminEventsScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const AdminEventsScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<AdminEventsScreen> createState() => _AdminEventsScreenState();
}

class _AdminEventsScreenState extends State<AdminEventsScreen> {
  final String baseUrl = 'http://10.0.2.2:8000/api';

  List<dynamic> events = [];
  List<dynamic> eventPdfs = [];

  bool isLoading = true;
  bool isPdfLibraryLoading = true;
  bool isUploadingStandalonePdf = false;

  final Set<String> pdfLoadingIds = {};

  final TextEditingController titleController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController venueController = TextEditingController();

  DateTime? selectedDate;
  TimeOfDay? selectedTime;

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

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    venueController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String formatDate(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  String formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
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
        Uri.parse('$baseUrl/admin/groups/$groupId/events'),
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
        showMessage('Failed to load events.');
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
      setState(() => isPdfLibraryLoading = true);
    }

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/admin/groups/$groupId/event-pdfs'),
        headers: authHeaders,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          eventPdfs = data is List ? data : (data['pdfs'] ?? []);
          isPdfLibraryLoading = false;
        });
      } else {
        setState(() => isPdfLibraryLoading = false);
        showMessage('Failed to load PDF library.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isPdfLibraryLoading = false);
      showMessage('Unable to connect to server.');
    }
  }

  // ==========================================
  // SELECT DATE AND TIME
  // ==========================================

  Future<void> pickDate(StateSetter setDialogState) async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date != null) {
      setDialogState(() => selectedDate = date);
    }
  }

  Future<void> pickTime(StateSetter setDialogState) async {
    final time = await showTimePicker(
      context: context,
      initialTime: selectedTime ?? TimeOfDay.now(),
    );

    if (time != null) {
      setDialogState(() => selectedTime = time);
    }
  }

  // ==========================================
  // ADD / EDIT EVENT
  // ==========================================

  void showEventDialog({Map<String, dynamic>? event}) {
    final bool isEditing = event != null;

    titleController.text = event?['title'] ?? '';
    descriptionController.text = event?['description'] ?? '';
    venueController.text = event?['venue'] ?? '';

    selectedDate = event != null ? DateTime.parse(event['date']) : null;

    selectedTime = event != null
        ? TimeOfDay(
            hour: int.parse(event['time'].toString().split(':')[0]),
            minute: int.parse(event['time'].toString().split(':')[1]),
          )
        : null;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? 'Edit Event' : 'Add Event'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Event Title',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Event Date'),
                      subtitle: Text(
                        selectedDate == null
                            ? 'Select date'
                            : formatDate(selectedDate!),
                      ),
                      trailing: const Icon(Icons.calendar_month),
                      onTap: () => pickDate(setDialogState),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Event Time'),
                      subtitle: Text(
                        selectedTime == null
                            ? 'Select time'
                            : selectedTime!.format(context),
                      ),
                      trailing: const Icon(Icons.access_time),
                      onTap: () => pickTime(setDialogState),
                    ),
                    const Divider(),
                    const SizedBox(height: 12),
                    TextField(
                      controller: venueController,
                      decoration: const InputDecoration(
                        labelText: 'Venue',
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
                    if (titleController.text.trim().isEmpty ||
                        descriptionController.text.trim().isEmpty ||
                        venueController.text.trim().isEmpty ||
                        selectedDate == null ||
                        selectedTime == null) {
                      showMessage('Please fill all required fields.');
                      return;
                    }

                    final body = {
                      'title': titleController.text.trim(),
                      'description': descriptionController.text.trim(),
                      'date': formatDate(selectedDate!),
                      'time': formatTime(selectedTime!),
                      'venue': venueController.text.trim(),
                    };

                    try {
                      final url = isEditing
                          ? '$baseUrl/admin/events/${event['id']}'
                          : '$baseUrl/admin/events';

                      final request = http.MultipartRequest(
                        'POST',
                        Uri.parse(url),
                      );

                      request.headers.addAll(authHeaders);
                      request.fields.addAll(body);

                      if (isEditing) {
                        request.fields['_method'] = 'PUT';
                      } else {
                        request.fields['group_id'] = groupId;
                      }

                      final streamedResponse = await request.send();
                      final response = await http.Response.fromStream(
                        streamedResponse,
                      );

                      if (!mounted) return;

                      if (response.statusCode == 200 ||
                          response.statusCode == 201) {
                        Navigator.pop(dialogContext);

                        showMessage(
                          isEditing
                              ? 'Event updated successfully.'
                              : 'Event added successfully.',
                        );

                        fetchEvents();
                      } else {
                        showMessage('Operation failed: ${response.body}');
                      }
                    } catch (e) {
                      showMessage('Unable to connect to server: $e');
                    }
                  },
                  child: Text(isEditing ? 'Update' : 'Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ==========================================
  // UPLOAD STANDALONE PDF
  // ==========================================

  Future<void> uploadStandalonePdf() async {
    try {
      final pdf = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (pdf == null) return;

      if (!mounted) return;

      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Upload PDF'),
          content: Text(
            'Selected file:\n${pdf.name}\n\n'
            'Upload this PDF to the Group PDF Library?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Upload'),
            ),
          ],
        ),
      );

      if (confirm != true || !mounted) return;

      setState(() => isUploadingStandalonePdf = true);

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/admin/groups/$groupId/event-pdfs'),
      );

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

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        showMessage('PDF uploaded successfully.');
        await fetchEventPdfs();
      } else {
        showMessage('PDF upload failed: ${response.body}');
      }
    } catch (e) {
      showMessage('Unable to upload PDF: $e');
    } finally {
      if (mounted) {
        setState(() => isUploadingStandalonePdf = false);
      }
    }
  }

  // ==========================================
  // REPLACE STANDALONE PDF
  // ==========================================

  Future<void> replaceStandalonePdf(dynamic id) async {
    try {
      final pdf = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (pdf == null) return;

      if (!mounted) return;

      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Replace PDF'),
          content: Text('Replace this PDF with:\n${pdf.name}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Replace'),
            ),
          ],
        ),
      );

      if (confirm != true || !mounted) return;

      final pdfId = id.toString();

      setState(() => pdfLoadingIds.add(pdfId));

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/admin/event-pdfs/$id/replace'),
      );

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

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage('PDF replaced successfully.');
        await fetchEventPdfs();
      } else {
        showMessage('PDF replacement failed: ${response.body}');
      }
    } catch (e) {
      showMessage('Unable to replace PDF: $e');
    } finally {
      if (mounted) {
        setState(() => pdfLoadingIds.remove(id.toString()));
      }
    }
  }

  // ==========================================
  // DELETE STANDALONE PDF
  // ==========================================

  Future<void> deleteStandalonePdf(dynamic id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete PDF'),
        content: const Text('Are you sure you want to delete this PDF?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete PDF'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/event-pdfs/$id'),
        headers: authHeaders,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage('PDF deleted successfully.');
        fetchEventPdfs();
      } else {
        showMessage('Failed to delete PDF: ${response.body}');
      }
    } catch (e) {
      showMessage('Unable to connect to server.');
    }
  }

  // ==========================================
  // EVENT-SPECIFIC PDF FUNCTIONS
  // ==========================================

  Future<void> uploadEventPdf(dynamic id) async {
    try {
      final pdf = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (pdf == null) return;

      if (!mounted) return;

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/admin/events/$id/pdf'),
      );

      request.headers.addAll(authHeaders);

      request.files.add(
        http.MultipartFile(
          'pdf',
          pdf.xFile.openRead(),
          await pdf.xFile.length(),
          filename: pdf.name,
        ),
      );

      setState(() => pdfLoadingIds.add('event_$id'));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        showMessage('Event PDF uploaded successfully.');
        fetchEvents();
      } else {
        showMessage('PDF upload failed: ${response.body}');
      }
    } catch (e) {
      showMessage('Unable to upload PDF: $e');
    } finally {
      if (mounted) {
        setState(() => pdfLoadingIds.remove('event_$id'));
      }
    }
  }

  Future<void> deleteEventPdf(dynamic id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete PDF'),
        content: const Text('Delete only the attached Event PDF?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete PDF'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/events/$id/pdf'),
        headers: authHeaders,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage('Event PDF deleted.');
        fetchEvents();
      } else {
        showMessage('Failed to delete PDF: ${response.body}');
      }
    } catch (e) {
      showMessage('Unable to connect to server.');
    }
  }

  // ==========================================
  // DELETE EVENT
  // ==========================================

  Future<void> deleteEvent(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Event'),
        content: const Text('Are you sure you want to delete this event?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/events/$id'),
        headers: authHeaders,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage('Event deleted successfully.');
        fetchEvents();
      } else {
        showMessage('Failed to delete event: ${response.body}');
      }
    } catch (e) {
      showMessage('Unable to connect to server.');
    }
  }

  // ==========================================
  // STANDALONE PDF LIBRARY UI
  // ==========================================

  Widget buildPdfLibrary() {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Event PDF Library',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh PDF Library',
                  onPressed: fetchEventPdfs,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const Text(
              'Upload PDFs independently without creating an Event.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isUploadingStandalonePdf
                    ? null
                    : uploadStandalonePdf,
                icon: isUploadingStandalonePdf
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file),
                label: Text(
                  isUploadingStandalonePdf ? 'Uploading...' : 'Upload PDF',
                ),
              ),
            ),

            const Divider(height: 24),

            if (isPdfLibraryLoading)
              const Center(child: CircularProgressIndicator())
            else if (eventPdfs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: Text('No PDFs uploaded yet.')),
              )
            else
              ...eventPdfs.map((pdf) {
                final id = pdf['id'];
                final loading = pdfLoadingIds.contains(id.toString());

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.picture_as_pdf,
                    color: Colors.red,
                    size: 32,
                  ),
                  title: Text(
                    pdf['file_name'] ?? 'PDF Document',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: const Text('Standalone PDF'),
                  trailing: loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'replace') {
                              replaceStandalonePdf(id);
                            } else if (value == 'delete') {
                              deleteStandalonePdf(id);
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
                );
              }),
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
      appBar: AppBar(title: const Text('Events')),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([fetchEvents(), fetchEventPdfs()]);
        },
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            buildPdfLibrary(),

            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                'Events',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),

            if (isLoading)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (events.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('No events added yet.')),
              )
            else
              ...events.map((event) {
                final hasPdf =
                    event['pdf_url'] != null &&
                    event['pdf_url'].toString().isNotEmpty;

                final eventId = event['id'];
                final isPdfLoading = pdfLoadingIds.contains('event_$eventId');

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event['title'] ?? '',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(event['description'] ?? ''),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(Icons.calendar_month),
                            const SizedBox(width: 8),
                            Text(event['date'] ?? ''),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.access_time),
                            const SizedBox(width: 8),
                            Text(
                              event['time']?.toString().substring(0, 5) ?? '',
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.location_on),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text('Venue: ${event['venue'] ?? ''}'),
                            ),
                          ],
                        ),

                        if (hasPdf) ...[
                          const SizedBox(height: 10),
                          const Row(
                            children: [
                              Icon(Icons.picture_as_pdf, color: Colors.red),
                              SizedBox(width: 8),
                              Text(
                                'PDF Attached',
                                style: TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],

                        const Divider(height: 24),

                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: isPdfLoading
                                ? null
                                : () => uploadEventPdf(eventId),
                            icon: isPdfLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.picture_as_pdf),
                            label: Text(
                              isPdfLoading
                                  ? 'Uploading...'
                                  : hasPdf
                                  ? 'Replace PDF'
                                  : 'Upload PDF',
                            ),
                          ),
                        ),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (hasPdf)
                              IconButton(
                                tooltip: 'Delete PDF',
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                onPressed: () => deleteEventPdf(eventId),
                              ),
                            IconButton(
                              tooltip: 'Edit Event',
                              icon: const Icon(
                                Icons.edit,
                                color: Colors.indigo,
                              ),
                              onPressed: () {
                                showEventDialog(
                                  event: Map<String, dynamic>.from(event),
                                );
                              },
                            ),
                            IconButton(
                              tooltip: 'Delete Event',
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () =>
                                  deleteEvent(int.parse(eventId.toString())),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showEventDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

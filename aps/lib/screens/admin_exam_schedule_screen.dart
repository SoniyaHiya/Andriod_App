import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';

class AdminExamScheduleScreen extends StatefulWidget {
  final String token;
  final dynamic group;

  const AdminExamScheduleScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<AdminExamScheduleScreen> createState() =>
      _AdminExamScheduleScreenState();
}

class _AdminExamScheduleScreenState extends State<AdminExamScheduleScreen> {
  final String baseUrl = 'http://10.0.2.2:8000/api';

  List<dynamic> examSchedules = [];
  List<dynamic> examSchedulePdfs = [];

  bool isLoading = true;
  bool isPdfLoading = true;
  bool isUploadingPdf = false;

  final examNameController = TextEditingController();
  final roomController = TextEditingController();
  final detailsController = TextEditingController();

  DateTime? selectedDate;
  TimeOfDay? selectedTime;

  PlatformFile? selectedPdf;

  int get groupId {
    if (widget.group is Map) {
      return int.parse(widget.group['id'].toString());
    }

    return int.parse(widget.group.id.toString());
  }

  Map<String, String> get headers => {
    'Accept': 'application/json',
    'Authorization': 'Bearer ${widget.token}',
  };

  @override
  void initState() {
    super.initState();
    fetchAllData();
  }

  @override
  void dispose() {
    examNameController.dispose();
    roomController.dispose();
    detailsController.dispose();
    super.dispose();
  }

  // ================= FETCH ALL DATA =================

  Future<void> fetchAllData() async {
    await Future.wait([fetchExamSchedules(), fetchExamSchedulePdfs()]);
  }

  // ================= FETCH EXAM SCHEDULES =================

  Future<void> fetchExamSchedules() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    final url = '$baseUrl/admin/groups/$groupId/exam-schedules';

    try {
      final response = await http.get(Uri.parse(url), headers: headers);

      debugPrint('ADMIN EXAM STATUS: ${response.statusCode}');
      debugPrint('ADMIN EXAM RESPONSE: ${response.body}');

      if (!mounted) return;

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        List<dynamic> schedules = [];

        if (decoded is List) {
          schedules = decoded;
        } else if (decoded is Map) {
          if (decoded['data'] is List) {
            schedules = decoded['data'];
          } else if (decoded['exam_schedules'] is List) {
            schedules = decoded['exam_schedules'];
          }
        }

        setState(() {
          examSchedules = schedules;
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });

        showMessage('Failed to load Exam Schedule (${response.statusCode})');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      showMessage('Connection error: $e');
    }
  }

  // ================= FETCH PDF LIBRARY =================

  Future<void> fetchExamSchedulePdfs() async {
    if (!mounted) return;

    setState(() {
      isPdfLoading = true;
    });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/admin/groups/$groupId/exam-schedule-pdfs'),
        headers: headers,
      );

      debugPrint('EXAM PDF STATUS: ${response.statusCode}');
      debugPrint('EXAM PDF RESPONSE: ${response.body}');

      if (!mounted) return;

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        List<dynamic> pdfs = [];

        if (decoded is List) {
          pdfs = decoded;
        } else if (decoded is Map && decoded['exam_schedule_pdfs'] is List) {
          pdfs = decoded['exam_schedule_pdfs'];
        } else if (decoded is Map && decoded['data'] is List) {
          pdfs = decoded['data'];
        }

        setState(() {
          examSchedulePdfs = pdfs;
          isPdfLoading = false;
        });
      } else {
        setState(() {
          isPdfLoading = false;
        });

        showMessage('Failed to load Exam Schedule PDF Library.');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isPdfLoading = false;
      });

      showMessage('PDF Library error: $e');
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // ================= PICK PDF =================

  Future<PlatformFile?> choosePdf() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (file == null) return null;

    final fileSize = await file.xFile.length();

    if (fileSize > 10 * 1024 * 1024) {
      if (mounted) {
        showMessage('PDF size must not exceed 10 MB.');
      }
      return null;
    }

    return file;
  }

  Future<void> pickPdf() async {
    final file = await choosePdf();

    if (!mounted) return;

    if (file != null) {
      setState(() {
        selectedPdf = file;
      });
    }
  }

  // ================= UPLOAD LIBRARY PDF =================

  Future<void> uploadLibraryPdf() async {
    final file = await choosePdf();

    if (file == null || !mounted) return;

    setState(() {
      isUploadingPdf = true;
    });

    try {
      final uri = Uri.parse(
        '$baseUrl/admin/groups/$groupId/exam-schedule-pdfs',
      );

      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(headers);

      final length = await file.xFile.length();

      request.files.add(
        http.MultipartFile(
          'pdf',
          file.xFile.openRead(),
          length,
          filename: file.name,
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        showMessage('Exam Schedule PDF uploaded successfully.');
        await fetchExamSchedulePdfs();
      } else {
        showMessage('Upload failed: ${response.body}');
      }
    } catch (e) {
      if (mounted) {
        showMessage('Upload error: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          isUploadingPdf = false;
        });
      }
    }
  }

  // ================= REPLACE LIBRARY PDF =================

  Future<void> replaceLibraryPdf(int id) async {
    final file = await choosePdf();

    if (file == null || !mounted) return;

    setState(() {
      isUploadingPdf = true;
    });

    try {
      final uri = Uri.parse('$baseUrl/admin/exam-schedule-pdfs/$id/replace');

      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(headers);

      final length = await file.xFile.length();

      request.files.add(
        http.MultipartFile(
          'pdf',
          file.xFile.openRead(),
          length,
          filename: file.name,
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage('PDF replaced successfully.');
        await fetchExamSchedulePdfs();
      } else {
        showMessage('Failed to replace PDF: ${response.body}');
      }
    } catch (e) {
      if (mounted) {
        showMessage('Replace error: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          isUploadingPdf = false;
        });
      }
    }
  }

  // ================= DELETE LIBRARY PDF =================

  Future<void> deleteLibraryPdf(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete PDF'),
        content: const Text(
          'Are you sure you want to delete this PDF from the library?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/exam-schedule-pdfs/$id'),
        headers: headers,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage('Library PDF deleted successfully.');
        fetchExamSchedulePdfs();
      } else {
        showMessage('Failed to delete PDF: ${response.body}');
      }
    } catch (e) {
      if (mounted) {
        showMessage('Delete error: $e');
      }
    }
  }

  // ================= DATE AND TIME =================

  Future<void> pickDate(StateSetter setDialogState) async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date != null) {
      setDialogState(() {
        selectedDate = date;
      });
    }
  }

  Future<void> pickTime(StateSetter setDialogState) async {
    final time = await showTimePicker(
      context: context,
      initialTime: selectedTime ?? TimeOfDay.now(),
    );

    if (time != null) {
      setDialogState(() {
        selectedTime = time;
      });
    }
  }

  String formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  // ================= SAVE EXAM SCHEDULE =================

  Future<void> saveExamSchedule({int? id}) async {
    if (examNameController.text.trim().isEmpty ||
        selectedDate == null ||
        selectedTime == null ||
        roomController.text.trim().isEmpty) {
      showMessage('Please fill in all required fields.');
      return;
    }

    try {
      final isEditing = id != null;

      final uri = Uri.parse(
        isEditing
            ? '$baseUrl/admin/exam-schedules/$id'
            : '$baseUrl/admin/exam-schedules',
      );

      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(headers);

      request.fields['exam_name'] = examNameController.text.trim();

      request.fields['date'] = formatDate(selectedDate!);
      request.fields['time'] = formatTime(selectedTime!);
      request.fields['room'] = roomController.text.trim();
      request.fields['details'] = detailsController.text.trim();

      if (!isEditing) {
        request.fields['group_id'] = groupId.toString();
      } else {
        request.fields['_method'] = 'PUT';
      }

      // Existing attached PDF functionality
      if (selectedPdf != null) {
        final pdfLength = await selectedPdf!.xFile.length();

        request.files.add(
          http.MultipartFile(
            'pdf',
            selectedPdf!.xFile.openRead(),
            pdfLength,
            filename: selectedPdf!.name,
          ),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        Navigator.pop(context);

        showMessage(
          isEditing
              ? 'Exam Schedule updated successfully.'
              : 'Exam Schedule added successfully.',
        );

        fetchExamSchedules();
      } else {
        showMessage('Failed to save Exam Schedule: ${response.body}');
      }
    } catch (e) {
      if (mounted) {
        showMessage('Error: $e');
      }
    }
  }

  // ================= DELETE ATTACHED PDF ONLY =================

  Future<void> deletePdf(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete PDF'),
        content: const Text('Do you want to delete only the attached PDF?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete PDF'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/exam-schedules/$id/pdf'),
        headers: headers,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage('PDF deleted successfully.');
        fetchExamSchedules();
      } else {
        showMessage('Failed to delete PDF: ${response.body}');
      }
    } catch (e) {
      if (mounted) {
        showMessage('Error: $e');
      }
    }
  }

  // ================= DELETE COMPLETE SCHEDULE =================

  Future<void> deleteExamSchedule(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Exam Schedule'),
        content: const Text(
          'Are you sure you want to delete this Exam Schedule and its attached PDF?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/exam-schedules/$id'),
        headers: headers,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage('Exam Schedule deleted successfully.');
        fetchExamSchedules();
      } else {
        showMessage('Failed to delete Exam Schedule.');
      }
    } catch (e) {
      if (mounted) {
        showMessage('Error: $e');
      }
    }
  }

  // ================= ADD / EDIT DIALOG =================

  void openExamDialog({Map<String, dynamic>? exam}) {
    final isEditing = exam != null;

    examNameController.text = exam?['exam_name']?.toString() ?? '';

    roomController.text = exam?['room']?.toString() ?? '';
    detailsController.text = exam?['details']?.toString() ?? '';

    selectedPdf = null;

    if (isEditing) {
      selectedDate = DateTime.tryParse(exam['date']?.toString() ?? '');

      final timeParts = (exam['time']?.toString() ?? '00:00').split(':');

      selectedTime = TimeOfDay(
        hour: int.tryParse(timeParts[0]) ?? 0,
        minute: int.tryParse(timeParts[1]) ?? 0,
      );
    } else {
      selectedDate = DateTime.now();
      selectedTime = TimeOfDay.now();
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final hasExistingPdf =
                isEditing &&
                (exam['pdf_path'] != null || exam['pdf_url'] != null);

            return AlertDialog(
              title: Text(
                isEditing ? 'Edit Exam Schedule' : 'Add Exam Schedule',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: examNameController,
                      decoration: const InputDecoration(
                        labelText: 'Exam Name *',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () => pickDate(setDialogState),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Exam Date *',
                          border: OutlineInputBorder(),
                        ),
                        child: Text(
                          selectedDate == null
                              ? 'Select Date'
                              : formatDate(selectedDate!),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () => pickTime(setDialogState),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Exam Time *',
                          border: OutlineInputBorder(),
                        ),
                        child: Text(
                          selectedTime == null
                              ? 'Select Time'
                              : selectedTime!.format(context),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: roomController,
                      decoration: const InputDecoration(
                        labelText: 'Room *',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: detailsController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Details',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (hasExistingPdf)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.picture_as_pdf, color: Colors.red),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text('PDF currently attached'),
                            ),
                            IconButton(
                              tooltip: 'Delete attached PDF',
                              onPressed: () async {
                                Navigator.pop(dialogContext);

                                await deletePdf(
                                  int.parse(exam['id'].toString()),
                                );
                              },
                              icon: const Icon(Icons.delete, color: Colors.red),
                            ),
                          ],
                        ),
                      ),

                    if (hasExistingPdf) const SizedBox(height: 10),

                    OutlinedButton.icon(
                      onPressed: () async {
                        await pickPdf();

                        if (context.mounted) {
                          setDialogState(() {});
                        }
                      },
                      icon: const Icon(Icons.upload_file),
                      label: Text(
                        selectedPdf == null
                            ? 'Choose PDF (Optional)'
                            : 'Change PDF',
                      ),
                    ),

                    if (selectedPdf != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.picture_as_pdf, color: Colors.red),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              selectedPdf!.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              setDialogState(() {
                                selectedPdf = null;
                              });
                            },
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 5),
                    const Text(
                      'PDF file is optional. Maximum size: 10 MB.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    saveExamSchedule(
                      id: isEditing ? int.parse(exam['id'].toString()) : null,
                    );
                  },
                  child: Text(isEditing ? 'Update' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ================= PDF LIBRARY SECTION =================

  Widget buildPdfLibrary() {
    return Card(
      margin: const EdgeInsets.all(12),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.library_books, color: Colors.indigo, size: 25),
                const SizedBox(width: 9),
                const Expanded(
                  child: Text(
                    'Exam Schedule PDF Library',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh PDF Library',
                  onPressed: fetchExamSchedulePdfs,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const Divider(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isUploadingPdf ? null : uploadLibraryPdf,
                icon: isUploadingPdf
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file),
                label: Text(isUploadingPdf ? 'Uploading...' : 'Upload New PDF'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 10),

            if (isPdfLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (examSchedulePdfs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: Text('No PDF available in the library.')),
              )
            else
              ...examSchedulePdfs.map((item) {
                final pdf = Map<String, dynamic>.from(item);
                final id = int.parse(pdf['id'].toString());

                return Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.grey.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.picture_as_pdf,
                        color: Colors.red,
                        size: 28,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          pdf['file_name']?.toString() ?? 'Exam Schedule PDF',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'PDF options',
                        onSelected: (value) {
                          if (value == 'replace') {
                            replaceLibraryPdf(id);
                          } else if (value == 'delete') {
                            deleteLibraryPdf(id);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'replace',
                            child: Row(
                              children: [
                                Icon(Icons.upload_file, color: Colors.blue),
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
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  // ================= EXAM CARD =================

  Widget buildExamCard(Map<String, dynamic> exam) {
    final id = int.parse(exam['id'].toString());

    final hasPdf = exam['pdf_path'] != null || exam['pdf_url'] != null;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.event_note, color: Colors.indigo),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    exam['exam_name']?.toString() ?? '',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Edit',
                  onPressed: () {
                    openExamDialog(exam: exam);
                  },
                  icon: const Icon(Icons.edit, color: Colors.blue),
                ),
                IconButton(
                  tooltip: 'Delete',
                  onPressed: () {
                    deleteExamSchedule(id);
                  },
                  icon: const Icon(Icons.delete, color: Colors.red),
                ),
              ],
            ),
            const Divider(),
            _infoRow(Icons.calendar_today, 'Date: ${exam['date'] ?? ''}'),
            _infoRow(Icons.access_time, 'Time: ${exam['time'] ?? ''}'),
            _infoRow(Icons.room, 'Room: ${exam['room'] ?? ''}'),
            if ((exam['details'] ?? '').toString().isNotEmpty)
              _infoRow(Icons.description, 'Details: ${exam['details']}'),
            if (hasPdf) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.picture_as_pdf, color: Colors.red),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('PDF attached')),
                  TextButton.icon(
                    onPressed: () => deletePdf(id),
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    label: const Text(
                      'Delete PDF',
                      style: TextStyle(color: Colors.red),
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

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.grey[700]),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  // ================= BUILD =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Exam Schedule'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: fetchAllData,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: fetchAllData,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  buildPdfLibrary(),
                  if (examSchedules.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 35),
                      child: Center(child: Text('No Exam Schedule Available')),
                    )
                  else
                    ...examSchedules.map(
                      (item) => buildExamCard(Map<String, dynamic>.from(item)),
                    ),
                  const SizedBox(height: 85),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => openExamDialog(),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}

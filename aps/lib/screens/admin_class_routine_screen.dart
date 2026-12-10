import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminClassRoutineScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const AdminClassRoutineScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<AdminClassRoutineScreen> createState() =>
      _AdminClassRoutineScreenState();
}

class _AdminClassRoutineScreenState extends State<AdminClassRoutineScreen> {
  List<dynamic> routines = [];
  List<dynamic> routinePdfs = [];

  bool isLoading = true;
  bool isPdfLoading = true;
  bool isUploadingPdf = false;

  static const String baseUrl = 'http://10.0.2.2:8000/api';

  final List<String> days = [
    'Saturday',
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
  ];

  Map<String, String> get authHeaders => {
    'Accept': 'application/json',
    'Authorization': 'Bearer ${widget.token}',
  };

  String get routinesUrl =>
      '$baseUrl/admin/groups/${widget.group['id']}/class-routines';

  String get routinePdfsUrl =>
      '$baseUrl/admin/groups/${widget.group['id']}/class-routine-pdfs';

  @override
  void initState() {
    super.initState();
    fetchRoutines();
    fetchRoutinePdfs();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Fetch class schedules.
  Future<void> fetchRoutines() async {
    if (mounted) {
      setState(() => isLoading = true);
    }

    try {
      final response = await http.get(
        Uri.parse(routinesUrl),
        headers: authHeaders,
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          routines = data['class_routines'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
        showMessage(data['message'] ?? 'Failed to load class schedules.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      showMessage('Could not connect to server.');
    }
  }

  // Fetch standalone Class Schedule PDFs.
  Future<void> fetchRoutinePdfs() async {
    if (mounted) {
      setState(() => isPdfLoading = true);
    }

    try {
      final response = await http.get(
        Uri.parse(routinePdfsUrl),
        headers: authHeaders,
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          routinePdfs = data is List
              ? data
              : (data['class_routine_pdfs'] ?? []);
          isPdfLoading = false;
        });
      } else {
        setState(() => isPdfLoading = false);
        showMessage(data['message'] ?? 'Failed to load PDF Library.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isPdfLoading = false);
      showMessage('Could not load PDF Library.');
    }
  }

  Future<void> refreshAll() async {
    await Future.wait([fetchRoutines(), fetchRoutinePdfs()]);
  }

  // Select PDF using file_picker 13.x API.
  Future<PlatformFile?> pickPdf() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (file == null) return null;

      final fileLength = await file.length();

      if (fileLength == null) {
        showMessage('Could not read the selected PDF.');
        return null;
      }

      if (fileLength > 10 * 1024 * 1024) {
        showMessage('PDF size must not exceed 10 MB.');
        return null;
      }

      return file;
    } catch (e) {
      showMessage('Could not select PDF file.');
      return null;
    }
  }

  // Upload or replace a standalone PDF.
  Future<void> uploadRoutinePdf({int? pdfId}) async {
    if (isUploadingPdf) return;

    final pdf = await pickPdf();
    if (pdf == null) return;

    if (mounted) {
      setState(() => isUploadingPdf = true);
    }

    try {
      final isReplacing = pdfId != null;

      final url = isReplacing
          ? '$baseUrl/admin/class-routine-pdfs/$pdfId/replace'
          : routinePdfsUrl;

      final request = http.MultipartRequest('POST', Uri.parse(url));

      request.headers.addAll(authHeaders);

      final pdfLength = await pdf.length();

      if (pdfLength == null) {
        showMessage('Could not read the selected PDF.');
        return;
      }

      request.files.add(
        http.MultipartFile(
          'pdf',
          pdf.xFile.openRead(),
          pdfLength,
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

        await fetchRoutinePdfs();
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
  Future<void> deleteRoutinePdf(int pdfId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/class-routine-pdfs/$pdfId'),
        headers: authHeaders,
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage(data['message'] ?? 'PDF deleted successfully.');
        fetchRoutinePdfs();
      } else {
        showMessage(data['message'] ?? 'Failed to delete PDF.');
      }
    } catch (e) {
      showMessage('Could not connect to server.');
    }
  }

  void confirmDeleteLibraryPdf(int id) {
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
                deleteRoutinePdf(id);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete PDF'),
            ),
          ],
        );
      },
    );
  }

  // Standalone PDF Library UI.
  Widget buildPdfLibrary() {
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
                    'Class Schedule PDF Library',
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
                    onPressed: () => uploadRoutinePdf(),
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Upload PDF'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo,
                      foregroundColor: Colors.white,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Upload PDFs independently without creating a class schedule.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 12),
            if (isPdfLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(14),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (routinePdfs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text('No Class Schedule PDFs uploaded yet.'),
                ),
              )
            else
              ...routinePdfs.map((pdf) {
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
                      pdf['file_name'] ?? 'Class Schedule PDF',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: const Text('PDF Document'),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'replace') {
                          uploadRoutinePdf(pdfId: pdfId);
                        } else if (value == 'delete') {
                          confirmDeleteLibraryPdf(pdfId);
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

  // Add or edit schedule dialog.
  void showRoutineDialog({Map<String, dynamic>? routine}) {
    final courseCodeController = TextEditingController(
      text: routine?['course_code'] ?? '',
    );

    final courseNameController = TextEditingController(
      text: routine?['course_name'] ?? '',
    );

    final roomController = TextEditingController(text: routine?['room'] ?? '');

    final instructorController = TextEditingController(
      text: routine?['instructor'] ?? '',
    );

    String selectedDay = routine?['day'] ?? 'Saturday';

    TimeOfDay selectedStartTime = routine?['start_time'] != null
        ? TimeOfDay(
            hour: int.parse(routine!['start_time'].split(':')[0]),
            minute: int.parse(routine['start_time'].split(':')[1]),
          )
        : const TimeOfDay(hour: 9, minute: 0);

    TimeOfDay selectedEndTime = routine?['end_time'] != null
        ? TimeOfDay(
            hour: int.parse(routine!['end_time'].split(':')[0]),
            minute: int.parse(routine['end_time'].split(':')[1]),
          )
        : const TimeOfDay(hour: 10, minute: 0);

    PlatformFile? selectedPdf;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final hasExistingPdf =
                routine != null &&
                (routine['pdf_path'] != null || routine['pdf_url'] != null);

            return AlertDialog(
              title: Text(
                routine == null ? 'Add Class Schedule' : 'Edit Class Schedule',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: courseCodeController,
                      decoration: const InputDecoration(
                        labelText: 'Course Code',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: courseNameController,
                      decoration: const InputDecoration(
                        labelText: 'Course Name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedDay,
                      decoration: const InputDecoration(
                        labelText: 'Day',
                        border: OutlineInputBorder(),
                      ),
                      items: days.map((day) {
                        return DropdownMenuItem(value: day, child: Text(day));
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => selectedDay = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Start Time'),
                      subtitle: Text(selectedStartTime.format(context)),
                      trailing: const Icon(Icons.access_time),
                      onTap: () async {
                        final time = await showTimePicker(
                          context: dialogContext,
                          initialTime: selectedStartTime,
                        );

                        if (time != null) {
                          setDialogState(() => selectedStartTime = time);
                        }
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('End Time'),
                      subtitle: Text(selectedEndTime.format(context)),
                      trailing: const Icon(Icons.access_time),
                      onTap: () async {
                        final time = await showTimePicker(
                          context: dialogContext,
                          initialTime: selectedEndTime,
                        );

                        if (time != null) {
                          setDialogState(() => selectedEndTime = time);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: roomController,
                      decoration: const InputDecoration(
                        labelText: 'Room (Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: instructorController,
                      decoration: const InputDecoration(
                        labelText: 'Instructor (Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.picture_as_pdf, color: Colors.red),
                              SizedBox(width: 8),
                              Text(
                                'PDF Attachment',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (selectedPdf != null)
                            Text(
                              'Selected: ${selectedPdf!.name}',
                              style: const TextStyle(color: Colors.green),
                            )
                          else if (hasExistingPdf)
                            const Text(
                              'An existing PDF is attached.',
                              style: TextStyle(color: Colors.green),
                            )
                          else
                            const Text(
                              'No PDF attached.',
                              style: TextStyle(color: Colors.grey),
                            ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final file = await pickPdf();

                              if (file != null) {
                                setDialogState(() {
                                  selectedPdf = file;
                                });
                              }
                            },
                            icon: const Icon(Icons.upload_file),
                            label: Text(
                              hasExistingPdf || selectedPdf != null
                                  ? 'Replace / Select PDF'
                                  : 'Upload PDF',
                            ),
                          ),
                          if (selectedPdf != null)
                            TextButton.icon(
                              onPressed: () {
                                setDialogState(() {
                                  selectedPdf = null;
                                });
                              },
                              icon: const Icon(Icons.close),
                              label: const Text('Remove selected file'),
                            ),
                        ],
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
                    if (courseCodeController.text.trim().isEmpty ||
                        courseNameController.text.trim().isEmpty) {
                      showMessage('Enter course code and name.');
                      return;
                    }

                    final startMinutes =
                        selectedStartTime.hour * 60 + selectedStartTime.minute;

                    final endMinutes =
                        selectedEndTime.hour * 60 + selectedEndTime.minute;

                    if (endMinutes <= startMinutes) {
                      showMessage('End time must be after start time.');
                      return;
                    }

                    Navigator.pop(dialogContext);

                    await saveRoutine(
                      routine: routine,
                      courseCode: courseCodeController.text.trim(),
                      courseName: courseNameController.text.trim(),
                      day: selectedDay,
                      startTime:
                          '${selectedStartTime.hour.toString().padLeft(2, '0')}:'
                          '${selectedStartTime.minute.toString().padLeft(2, '0')}',
                      endTime:
                          '${selectedEndTime.hour.toString().padLeft(2, '0')}:'
                          '${selectedEndTime.minute.toString().padLeft(2, '0')}',
                      room: roomController.text.trim(),
                      instructor: instructorController.text.trim(),
                      pdf: selectedPdf,
                    );
                  },
                  child: Text(routine == null ? 'Add' : 'Update'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Save schedule with optional attached PDF.
  Future<void> saveRoutine({
    Map<String, dynamic>? routine,
    required String courseCode,
    required String courseName,
    required String day,
    required String startTime,
    required String endTime,
    required String room,
    required String instructor,
    PlatformFile? pdf,
  }) async {
    final isEditing = routine != null;

    final url = isEditing
        ? '$baseUrl/admin/class-routines/${routine['id']}'
        : '$baseUrl/admin/class-routines';

    try {
      final request = http.MultipartRequest('POST', Uri.parse(url));

      request.headers.addAll(authHeaders);

      if (isEditing) {
        request.fields['_method'] = 'PUT';
      }

      request.fields.addAll({
        'course_code': courseCode,
        'course_name': courseName,
        'day': day,
        'start_time': startTime,
        'end_time': endTime,
        'room': room,
        'instructor': instructor,
        if (!isEditing) 'group_id': widget.group['id'].toString(),
      });

      if (pdf != null) {
        final pdfLength = await pdf.length();

        if (pdfLength == null) {
          showMessage('Could not read the selected PDF.');
          return;
        }

        request.files.add(
          http.MultipartFile(
            'pdf',
            pdf.xFile.openRead(),
            pdfLength,
            filename: pdf.name,
          ),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        showMessage(data['message'] ?? 'Class schedule saved successfully.');
        fetchRoutines();
      } else {
        showMessage(data['message'] ?? 'Failed to save class schedule.');
      }
    } catch (e) {
      if (!mounted) return;
      showMessage('Could not connect to server.');
    }
  }

  // Delete only attached PDF.
  Future<void> deletePdf(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/class-routines/$id/pdf'),
        headers: authHeaders,
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage(data['message'] ?? 'PDF deleted successfully.');
        fetchRoutines();
      } else {
        showMessage(data['message'] ?? 'Failed to delete PDF.');
      }
    } catch (e) {
      if (!mounted) return;
      showMessage('Could not connect to server.');
    }
  }

  void confirmDeletePdf(int id) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete PDF'),
          content: const Text(
            'Are you sure you want to delete only the attached PDF?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                deletePdf(id);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete PDF'),
            ),
          ],
        );
      },
    );
  }

  // Delete complete schedule.
  Future<void> deleteRoutine(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/class-routines/$id'),
        headers: authHeaders,
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage(data['message'] ?? 'Class schedule deleted successfully.');
        fetchRoutines();
      } else {
        showMessage(data['message'] ?? 'Failed to delete class schedule.');
      }
    } catch (e) {
      if (!mounted) return;
      showMessage('Could not connect to server.');
    }
  }

  void confirmDelete(int id) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Class Schedule'),
          content: const Text(
            'Are you sure you want to delete this class schedule?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                deleteRoutine(id);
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

  // Class schedule card.
  Widget routineCard(Map<String, dynamic> routine) {
    final hasPdf = routine['pdf_path'] != null || routine['pdf_url'] != null;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.calendar_month)),
        title: Text('${routine['course_code']} - ${routine['course_name']}'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${routine['day']}\n'
              '${routine['start_time']} - ${routine['end_time']}\n'
              'Room: ${routine['room'] ?? 'Not assigned'}\n'
              'Instructor: ${routine['instructor'] ?? 'Not assigned'}',
            ),
            if (hasPdf)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Icon(Icons.picture_as_pdf, color: Colors.red, size: 18),
                    SizedBox(width: 5),
                    Text('PDF attached', style: TextStyle(color: Colors.green)),
                  ],
                ),
              ),
          ],
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              showRoutineDialog(routine: routine);
            } else if (value == 'delete_pdf') {
              confirmDeletePdf(int.parse(routine['id'].toString()));
            } else if (value == 'delete') {
              confirmDelete(int.parse(routine['id'].toString()));
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'edit',
              child: Text('Edit / Upload PDF'),
            ),
            if (hasPdf)
              const PopupMenuItem(
                value: 'delete_pdf',
                child: Text('Delete PDF'),
              ),
            const PopupMenuItem(
              value: 'delete',
              child: Text('Delete Schedule'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Class Schedule'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: refreshAll, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: refreshAll,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          children: [
            buildPdfLibrary(),
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Class Schedule List',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            if (isLoading)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (routines.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 30),
                child: Center(
                  child: Text(
                    'No class schedules added yet.',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              )
            else
              ...routines.map(
                (routine) => routineCard(Map<String, dynamic>.from(routine)),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: showRoutineDialog,
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}

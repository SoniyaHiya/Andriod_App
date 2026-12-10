import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';

import '../services/notification_service.dart';

class AdminAssignmentsScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const AdminAssignmentsScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<AdminAssignmentsScreen> createState() => _AdminAssignmentsScreenState();
}

class _AdminAssignmentsScreenState extends State<AdminAssignmentsScreen> {
  List<dynamic> assignments = [];
  List<dynamic> courses = [];
  List<dynamic> assignmentPdfs = [];

  bool isLoading = true;
  bool isPdfLoading = true;
  bool isUploadingPdf = false;

  static const String baseUrl = 'http://10.0.2.2:8000/api';

  Map<String, String> get headers => {
    'Accept': 'application/json',
    'Authorization': 'Bearer ${widget.token}',
  };

  String get assignmentPdfsUrl =>
      '$baseUrl/admin/groups/${widget.group['id']}/assignment-pdfs';

  @override
  void initState() {
    super.initState();
    fetchData();
    fetchAssignmentPdfs();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Fetch assignments and courses.
  Future<void> fetchData() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      final assignmentResponse = await http.get(
        Uri.parse('$baseUrl/admin/groups/${widget.group['id']}/assignments'),
        headers: headers,
      );

      final courseResponse = await http.get(
        Uri.parse('$baseUrl/admin/groups/${widget.group['id']}/courses'),
        headers: headers,
      );

      final assignmentData = jsonDecode(assignmentResponse.body);
      final courseData = jsonDecode(courseResponse.body);

      if (assignmentResponse.statusCode == 200 &&
          courseResponse.statusCode == 200) {
        final loadedAssignments = List<dynamic>.from(
          assignmentData['assignments'] ?? [],
        );

        loadedAssignments.sort((a, b) {
          return (b['id'] as num).compareTo(a['id'] as num);
        });

        // Schedule or cancel assignment reminders.
        for (final item in loadedAssignments) {
          final assignment = Map<String, dynamic>.from(item);
          final assignmentId = (assignment['id'] as num).toInt();
          final deadlineValue = assignment['deadline'];

          try {
            if (deadlineValue == null) {
              await NotificationService.cancelAssignmentReminders(assignmentId);
            } else {
              final parsedDeadline = DateTime.tryParse(
                deadlineValue.toString(),
              );

              if (parsedDeadline == null) {
                await NotificationService.cancelAssignmentReminders(
                  assignmentId,
                );
              } else {
                await NotificationService.scheduleAssignmentReminders(
                  assignmentId: assignmentId,
                  assignmentTitle: assignment['title'] ?? 'Assignment',
                  deadline: parsedDeadline.toLocal(),
                );
              }
            }
          } catch (e) {
            debugPrint('Notification scheduling error: $e');
          }
        }

        // Check pending notifications.
        try {
          final pendingNotifications = await NotificationService.notifications
              .pendingNotificationRequests();

          debugPrint('Pending notifications: ${pendingNotifications.length}');
        } catch (e) {
          debugPrint('Could not check pending notifications: $e');
        }

        if (!mounted) return;

        setState(() {
          assignments = loadedAssignments;
          courses = courseData['courses'] ?? [];
          isLoading = false;
        });
      } else {
        if (!mounted) return;

        setState(() {
          isLoading = false;
        });

        showMessage(
          assignmentData['message'] ??
              courseData['message'] ??
              'Failed to load data.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      showMessage('Could not connect to server.');
    }
  }

  // Fetch standalone Assignment PDFs.
  Future<void> fetchAssignmentPdfs() async {
    if (mounted) {
      setState(() => isPdfLoading = true);
    }

    try {
      final response = await http.get(
        Uri.parse(assignmentPdfsUrl),
        headers: headers,
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          assignmentPdfs = data['assignment_pdfs'] ?? [];
          isPdfLoading = false;
        });
      } else {
        setState(() => isPdfLoading = false);

        showMessage(
          data['message'] ?? 'Failed to load Assignment PDF Library.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => isPdfLoading = false);
      showMessage('Could not load Assignment PDF Library.');
    }
  }

  // Refresh all sections.
  Future<void> refreshAll() async {
    await Future.wait([fetchData(), fetchAssignmentPdfs()]);
  }

  String formatDeadline(DateTime deadline) {
    final year = deadline.year.toString();
    final month = deadline.month.toString().padLeft(2, '0');
    final day = deadline.day.toString().padLeft(2, '0');
    final hour = deadline.hour.toString().padLeft(2, '0');
    final minute = deadline.minute.toString().padLeft(2, '0');

    return '$day-$month-$year  $hour:$minute';
  }

  // Select PDF.
  Future<PlatformFile?> pickPdf() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (file == null) return null;

      final pdfBytes = await file.readAsBytes();

      if (pdfBytes.isEmpty) {
        showMessage('Could not read selected PDF.');
        return null;
      }

      if (pdfBytes.length > 10 * 1024 * 1024) {
        showMessage('PDF size must not exceed 10 MB.');
        return null;
      }

      return file;
    } catch (e) {
      showMessage('Could not select PDF.');
      return null;
    }
  }

  // Upload or replace standalone Assignment PDF.
  Future<void> uploadAssignmentPdf({int? pdfId}) async {
    if (isUploadingPdf) return;

    final pdf = await pickPdf();
    if (pdf == null) return;

    final pdfBytes = await pdf.readAsBytes();

    if (mounted) {
      setState(() => isUploadingPdf = true);
    }

    try {
      final url = pdfId == null
          ? assignmentPdfsUrl
          : '$baseUrl/admin/assignment-pdfs/$pdfId/replace';

      final request = http.MultipartRequest('POST', Uri.parse(url));

      request.headers.addAll(headers);

      request.files.add(
        http.MultipartFile.fromBytes('pdf', pdfBytes, filename: pdf.name),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        showMessage(
          data['message'] ??
              (pdfId == null
                  ? 'PDF uploaded successfully.'
                  : 'PDF replaced successfully.'),
        );

        await fetchAssignmentPdfs();
      } else {
        showMessage(data['message'] ?? 'PDF upload failed.');
      }
    } catch (e) {
      if (!mounted) return;

      showMessage('Could not upload PDF.');
    } finally {
      if (mounted) {
        setState(() => isUploadingPdf = false);
      }
    }
  }

  // Delete standalone PDF only.
  Future<void> deleteAssignmentLibraryPdf(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/assignment-pdfs/$id'),
        headers: headers,
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage(data['message'] ?? 'PDF deleted successfully.');
        await fetchAssignmentPdfs();
      } else {
        showMessage(data['message'] ?? 'Failed to delete PDF.');
      }
    } catch (e) {
      if (!mounted) return;

      showMessage('Could not connect to server.');
    }
  }

  // Confirm standalone PDF deletion.
  void confirmDeleteAssignmentLibraryPdf(int id) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete PDF'),
          content: const Text(
            'Are you sure you want to delete this PDF from the library?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                deleteAssignmentLibraryPdf(id);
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

  // Standalone Assignment PDF Library UI.
  Widget buildAssignmentPdfLibrary() {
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
                    'Assignment PDF Library',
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
                    onPressed: () => uploadAssignmentPdf(),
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
              'Upload PDFs independently without creating an assignment.',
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
            else if (assignmentPdfs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: Text('No Assignment PDFs uploaded yet.')),
              )
            else
              ...assignmentPdfs.map((pdf) {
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
                      pdf['file_name'] ?? 'Assignment PDF',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: const Text('PDF Document'),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'replace') {
                          uploadAssignmentPdf(pdfId: pdfId);
                        } else if (value == 'delete') {
                          confirmDeleteAssignmentLibraryPdf(pdfId);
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

  // Add or edit assignment dialog.
  void showAssignmentDialog({Map<String, dynamic>? assignment}) {
    if (courses.isEmpty) {
      showMessage('Please add a course first.');
      return;
    }

    final bool isEditing = assignment != null;

    final titleController = TextEditingController(
      text: assignment?['title']?.toString() ?? '',
    );

    final descriptionController = TextEditingController(
      text: assignment?['description']?.toString() ?? '',
    );

    final attachmentController = TextEditingController(
      text: assignment?['attachment']?.toString() ?? '',
    );

    int selectedCourseId = assignment != null
        ? (assignment['course_id'] as num).toInt()
        : (courses.first['id'] as num).toInt();

    DateTime? selectedDeadline;

    if (assignment?['deadline'] != null) {
      selectedDeadline = DateTime.tryParse(assignment!['deadline'].toString())
          ?.toLocal();
    }

    PlatformFile? selectedPdf;
    bool saving = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? 'Edit Assignment' : 'Add Assignment'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Assignment Title',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: selectedCourseId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Course',
                        border: OutlineInputBorder(),
                      ),
                      items: courses.map((course) {
                        return DropdownMenuItem<int>(
                          value: (course['id'] as num).toInt(),
                          child: Text(
                            '${course['code']} - ${course['name']}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: saving
                          ? null
                          : (value) {
                              if (value != null) {
                                setDialogState(() {
                                  selectedCourseId = value;
                                });
                              }
                            },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: attachmentController,
                      decoration: const InputDecoration(
                        labelText: 'Attachment URL (Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Assignment Deadline (Optional)',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: saving
                          ? null
                          : () async {
                              final now = DateTime.now();

                              final pickedDate = await showDatePicker(
                                context: context,
                                initialDate: selectedDeadline ?? now,
                                firstDate: DateTime(
                                  now.year,
                                  now.month,
                                  now.day,
                                ),
                                lastDate: DateTime(now.year + 10),
                              );

                              if (pickedDate != null) {
                                setDialogState(() {
                                  final oldTime = selectedDeadline ?? now;

                                  selectedDeadline = DateTime(
                                    pickedDate.year,
                                    pickedDate.month,
                                    pickedDate.day,
                                    oldTime.hour,
                                    oldTime.minute,
                                  );
                                });
                              }
                            },
                      icon: const Icon(Icons.calendar_month),
                      label: Text(
                        selectedDeadline == null
                            ? 'Select Deadline Date'
                            : '${selectedDeadline!.day.toString().padLeft(2, '0')}-'
                                  '${selectedDeadline!.month.toString().padLeft(2, '0')}-'
                                  '${selectedDeadline!.year}',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: saving
                          ? null
                          : () async {
                              final now = TimeOfDay.now();

                              final pickedTime = await showTimePicker(
                                context: context,
                                initialTime: selectedDeadline != null
                                    ? TimeOfDay.fromDateTime(selectedDeadline!)
                                    : now,
                              );

                              if (pickedTime != null) {
                                setDialogState(() {
                                  final oldDate =
                                      selectedDeadline ?? DateTime.now();

                                  selectedDeadline = DateTime(
                                    oldDate.year,
                                    oldDate.month,
                                    oldDate.day,
                                    pickedTime.hour,
                                    pickedTime.minute,
                                  );
                                });
                              }
                            },
                      icon: const Icon(Icons.access_time),
                      label: Text(
                        selectedDeadline == null
                            ? 'Select Deadline Time'
                            : 'Time: ${selectedDeadline!.hour.toString().padLeft(2, '0')}:'
                                  '${selectedDeadline!.minute.toString().padLeft(2, '0')}',
                      ),
                    ),
                    if (selectedDeadline != null)
                      TextButton.icon(
                        onPressed: saving
                            ? null
                            : () {
                                setDialogState(() {
                                  selectedDeadline = null;
                                });
                              },
                        icon: const Icon(Icons.clear),
                        label: const Text('Remove Deadline'),
                      ),
                    const Divider(height: 28),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Assignment PDF (Optional)',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: saving
                          ? null
                          : () async {
                              final file = await pickPdf();

                              if (file != null) {
                                setDialogState(() {
                                  selectedPdf = file;
                                });
                              }
                            },
                      icon: const Icon(Icons.upload_file),
                      label: const Text('Choose PDF'),
                    ),
                    if (selectedPdf != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Selected: ${selectedPdf!.name}',
                          style: const TextStyle(color: Colors.green),
                        ),
                      )
                    else if (assignment?['pdf_path'] != null)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Existing PDF attached. Select another PDF to replace it.',
                          style: TextStyle(color: Colors.indigo),
                        ),
                      )
                    else
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'No PDF selected.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                          titleController.dispose();
                          descriptionController.dispose();
                          attachmentController.dispose();
                        },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (titleController.text.trim().isEmpty ||
                              descriptionController.text.trim().isEmpty) {
                            showMessage('Enter title and description.');
                            return;
                          }

                          if (selectedDeadline != null &&
                              !selectedDeadline!.isAfter(DateTime.now())) {
                            showMessage('Deadline must be in the future.');
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          final deadline = selectedDeadline;
                          final title = titleController.text.trim();
                          final description = descriptionController.text.trim();
                          final attachment = attachmentController.text.trim();

                          Navigator.pop(dialogContext);

                          await saveAssignment(
                            assignment: assignment,
                            courseId: selectedCourseId,
                            title: title,
                            description: description,
                            attachment: attachment,
                            deadline: deadline,
                            pdfFile: selectedPdf,
                          );

                          titleController.dispose();
                          descriptionController.dispose();
                          attachmentController.dispose();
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

  // Add or update assignment with optional attached PDF.
  Future<void> saveAssignment({
    Map<String, dynamic>? assignment,
    required int courseId,
    required String title,
    required String description,
    required String attachment,
    DateTime? deadline,
    PlatformFile? pdfFile,
  }) async {
    final bool isEditing = assignment != null;

    final url = isEditing
        ? '$baseUrl/admin/assignments/${assignment['id']}'
        : '$baseUrl/admin/assignments';

    try {
      final request = http.MultipartRequest('POST', Uri.parse(url));

      request.headers.addAll(headers);

      if (isEditing) {
        request.fields['_method'] = 'PUT';
      }

      request.fields['course_id'] = courseId.toString();
      request.fields['title'] = title;
      request.fields['description'] = description;
      request.fields['attachment'] = attachment;
      request.fields['deadline'] = deadline?.toIso8601String() ?? '';

      if (!isEditing) {
        request.fields['group_id'] = widget.group['id'].toString();
      }

      // Attach or replace PDF.
      if (pdfFile != null) {
        final pdfBytes = await pdfFile.readAsBytes();

        if (pdfBytes.isEmpty) {
          showMessage('Could not read selected PDF.');
          return;
        }

        if (pdfBytes.length > 10 * 1024 * 1024) {
          showMessage('PDF size must be less than 10 MB.');
          return;
        }

        request.files.add(
          http.MultipartFile.fromBytes('pdf', pdfBytes, filename: pdfFile.name),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        showMessage(data['message'] ?? 'Assignment saved successfully.');
        await fetchData();
      } else {
        debugPrint('Assignment save error: ${response.body}');
        showMessage(data['message'] ?? 'Failed to save assignment.');
      }
    } catch (e) {
      if (!mounted) return;

      debugPrint('Assignment save exception: $e');
      showMessage('Could not connect to server.');
    }
  }

  // Delete only the attached PDF.
  Future<void> deletePdf(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete PDF'),
          content: const Text(
            'Are you sure you want to delete this assignment PDF?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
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

    if (confirm != true) return;

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/assignments/$id/pdf'),
        headers: headers,
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage(data['message'] ?? 'PDF deleted successfully.');
        await fetchData();
      } else {
        debugPrint('PDF delete error: ${response.body}');
        showMessage(data['message'] ?? 'Failed to delete PDF.');
      }
    } catch (e) {
      if (!mounted) return;

      showMessage('Could not connect to server.');
    }
  }

  // Delete complete assignment.
  Future<void> deleteAssignment(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/assignments/$id'),
        headers: headers,
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        try {
          await NotificationService.cancelAssignmentReminders(id);
        } catch (e) {
          debugPrint('Notification cancellation error: $e');
        }

        if (!mounted) return;

        showMessage(data['message'] ?? 'Assignment deleted successfully.');
        await fetchData();
      } else {
        if (!mounted) return;

        showMessage(data['message'] ?? 'Failed to delete assignment.');
      }
    } catch (e) {
      if (!mounted) return;

      showMessage('Could not connect to server.');
    }
  }

  // Confirm before deleting assignment.
  void confirmDelete(int id) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Assignment'),
          content: const Text(
            'Are you sure you want to delete this assignment?',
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
                Navigator.pop(dialogContext);
                deleteAssignment(id);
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

  // Assignment card.
  Widget assignmentCard(Map<String, dynamic> assignment) {
    final course = assignment['course'];

    final deadline = assignment['deadline'] != null
        ? DateTime.tryParse(assignment['deadline'].toString())?.toLocal()
        : null;

    final int id = (assignment['id'] as num).toInt();

    final bool hasPdf =
        assignment['pdf_path'] != null &&
        assignment['pdf_path'].toString().isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(child: Icon(Icons.assignment_rounded)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    assignment['title'] ?? 'Assignment',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('Course: ${course?['code'] ?? 'Unknown'}'),
                  const SizedBox(height: 4),
                  Text(
                    assignment['description'] ?? '',
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (deadline != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Deadline: ${formatDeadline(deadline)}',
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  if (hasPdf)
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      children: [
                        const Icon(
                          Icons.picture_as_pdf,
                          color: Colors.red,
                          size: 20,
                        ),
                        const Text(
                          'PDF attached',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => deletePdf(id),
                          icon: const Icon(
                            Icons.delete,
                            color: Colors.red,
                            size: 18,
                          ),
                          label: const Text(
                            'Delete PDF',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    )
                  else
                    const Text(
                      'No PDF attached',
                      style: TextStyle(color: Colors.grey),
                    ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              padding: EdgeInsets.zero,
              onSelected: (value) {
                if (value == 'edit') {
                  showAssignmentDialog(assignment: assignment);
                } else if (value == 'delete') {
                  confirmDelete(id);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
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
        title: const Text('Assignments'),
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
            buildAssignmentPdfLibrary(),

            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Assignment List',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),

            if (isLoading)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (assignments.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 30),
                child: Center(
                  child: Text(
                    'No assignments added yet.',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              )
            else
              ...assignments.map(
                (assignment) =>
                    assignmentCard(Map<String, dynamic>.from(assignment)),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showAssignmentDialog();
        },
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}

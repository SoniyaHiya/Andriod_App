import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';

class AdminNoticesScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const AdminNoticesScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<AdminNoticesScreen> createState() => _AdminNoticesScreenState();
}

class _AdminNoticesScreenState extends State<AdminNoticesScreen> {
  List<dynamic> notices = [];
  List<dynamic> noticePdfs = [];

  bool isLoading = true;
  bool isPdfLoading = true;

  final String baseUrl = 'http://10.0.2.2:8000/api';

  @override
  void initState() {
    super.initState();
    fetchNotices();
    fetchNoticePdfs();
  }

  Map<String, String> get headers => {
    'Accept': 'application/json',
    'Authorization': 'Bearer ${widget.token}',
    'Content-Type': 'application/json',
  };

  // ==========================================
  // Notice Management
  // ==========================================

  Future<void> fetchNotices() async {
    if (mounted) {
      setState(() => isLoading = true);
    }

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/admin/groups/${widget.group['id']}/notices'),
        headers: headers,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          notices = data['notices'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
        showMessage('Failed to load notices.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      showMessage('Could not connect to server.');
    }
  }

  // ==========================================
  // Standalone Notice PDF Library
  // ==========================================

  Future<void> fetchNoticePdfs() async {
    if (mounted) {
      setState(() => isPdfLoading = true);
    }

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/admin/groups/${widget.group['id']}/notice-pdfs'),
        headers: headers,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          noticePdfs = data['notice_pdfs'] ?? [];
          isPdfLoading = false;
        });
      } else {
        setState(() => isPdfLoading = false);
        showMessage('Failed to load Notice PDF Library.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isPdfLoading = false);
      showMessage('Could not connect to server.');
    }
  }

  Future<PlatformFile?> pickPdf() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      return file;
    } catch (e) {
      showMessage('Could not select PDF.');
      return null;
    }
  }

  Future<void> uploadNoticePdf() async {
    final file = await pickPdf();

    if (file == null) return;

    try {
      final bytes = await file.readAsBytes();

      if (bytes.isEmpty) {
        showMessage('Could not read selected PDF.');
        return;
      }

      if (bytes.length > 10 * 1024 * 1024) {
        showMessage('PDF size must be less than 10 MB.');
        return;
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/admin/groups/${widget.group['id']}/notice-pdfs'),
      );

      request.headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer ${widget.token}',
      });

      request.files.add(
        http.MultipartFile.fromBytes('pdf', bytes, filename: file.name),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (!mounted) return;

      if (response.statusCode == 201) {
        showMessage('Notice PDF uploaded successfully.');
        await fetchNoticePdfs();
      } else {
        debugPrint('Notice PDF upload error: ${response.body}');
        showMessage('Failed to upload Notice PDF.');
      }
    } catch (e) {
      debugPrint('Notice PDF upload exception: $e');
      showMessage('Could not connect to server.');
    }
  }

  Future<void> replaceNoticePdf(dynamic pdfId) async {
    final file = await pickPdf();

    if (file == null) return;

    try {
      final bytes = await file.readAsBytes();

      if (bytes.isEmpty) {
        showMessage('Could not read selected PDF.');
        return;
      }

      if (bytes.length > 10 * 1024 * 1024) {
        showMessage('PDF size must be less than 10 MB.');
        return;
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/admin/notice-pdfs/$pdfId/replace'),
      );

      request.headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer ${widget.token}',
      });

      request.files.add(
        http.MultipartFile.fromBytes('pdf', bytes, filename: file.name),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage('Notice PDF replaced successfully.');
        await fetchNoticePdfs();
      } else {
        debugPrint('Notice PDF replace error: ${response.body}');
        showMessage('Failed to replace Notice PDF.');
      }
    } catch (e) {
      showMessage('Could not connect to server.');
    }
  }

  Future<void> deleteNoticeLibraryPdf(dynamic pdfId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Notice PDF'),
          content: const Text(
            'Are you sure you want to delete this PDF from the library?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/notice-pdfs/$pdfId'),
        headers: headers,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage('Notice PDF deleted successfully.');
        await fetchNoticePdfs();
      } else {
        debugPrint('Notice PDF delete error: ${response.body}');
        showMessage('Failed to delete Notice PDF.');
      }
    } catch (e) {
      if (!mounted) return;
      showMessage('Could not connect to server.');
    }
  }

  Widget noticePdfLibraryCard(Map<String, dynamic> pdf) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Colors.red,
          child: Icon(Icons.picture_as_pdf, color: Colors.white),
        ),
        title: Text(
          pdf['file_name']?.toString() ?? 'Notice PDF',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: const Text('Standalone Notice PDF'),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'replace') {
              replaceNoticePdf(pdf['id']);
            } else if (value == 'delete') {
              deleteNoticeLibraryPdf(pdf['id']);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'replace',
              child: Row(
                children: [
                  Icon(Icons.upload_file, color: Colors.indigo),
                  SizedBox(width: 8),
                  Text('Replace PDF'),
                ],
              ),
            ),
            const PopupMenuItem(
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
  }

  Widget noticePdfLibrarySection() {
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.picture_as_pdf, color: Colors.red, size: 26),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Notice PDF Library',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  onPressed: isPdfLoading ? null : fetchNoticePdfs,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refresh',
                ),
              ],
            ),

            const SizedBox(height: 8),

            const Text(
              'Upload Notice PDFs separately from individual notices.',
              style: TextStyle(color: Colors.grey),
            ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: uploadNoticePdf,
              icon: const Icon(Icons.upload_file),
              label: const Text('Upload Notice PDF'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
              ),
            ),

            const Divider(height: 24),

            if (isPdfLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (noticePdfs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: Text('No PDFs in Notice Library yet.')),
              )
            else
              ...noticePdfs.map(
                (pdf) => noticePdfLibraryCard(pdf as Map<String, dynamic>),
              ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // Common Methods
  // ==========================================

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

  // ==========================================
  // Notice Add / Edit Dialog
  // ==========================================

  void showNoticeDialog({Map<String, dynamic>? notice}) {
    final bool isEditing = notice != null;

    final titleController = TextEditingController(
      text: notice?['title']?.toString() ?? '',
    );

    final descriptionController = TextEditingController(
      text: notice?['description']?.toString() ?? '',
    );

    DateTime selectedDate = notice != null
        ? DateTime.tryParse(notice['date'].toString()) ?? DateTime.now()
        : DateTime.now();

    PlatformFile? selectedPdf;
    bool saving = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? 'Edit Notice' : 'Add Notice'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Notice Title',
                        border: OutlineInputBorder(),
                      ),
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

                    const SizedBox(height: 16),

                    Row(
                      children: [
                        const Icon(Icons.calendar_today),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('Date: ${formatDate(selectedDate)}'),
                        ),
                        TextButton(
                          onPressed: saving
                              ? null
                              : () async {
                                  final pickedDate = await showDatePicker(
                                    context: dialogContext,
                                    initialDate: selectedDate,
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime(2100),
                                  );

                                  if (pickedDate != null) {
                                    setDialogState(() {
                                      selectedDate = pickedDate;
                                    });
                                  }
                                },
                          child: const Text('Select'),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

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

                    const SizedBox(height: 8),

                    if (selectedPdf != null)
                      Text(
                        'Selected: ${selectedPdf!.name}',
                        style: const TextStyle(color: Colors.green),
                      )
                    else if (isEditing && notice['pdf_path'] != null)
                      const Text(
                        'Existing PDF is attached. '
                        'Choose another PDF to replace it.',
                        style: TextStyle(color: Colors.indigo),
                      )
                    else
                      const Text(
                        'No PDF selected (optional)',
                        style: TextStyle(color: Colors.grey),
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
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final title = titleController.text.trim();
                          final description = descriptionController.text.trim();

                          if (title.isEmpty || description.isEmpty) {
                            showMessage('Please fill in all fields.');
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          Navigator.pop(dialogContext);

                          await saveNotice(
                            title: title,
                            description: description,
                            date: formatDate(selectedDate),
                            noticeId: notice?['id'],
                            pdfFile: selectedPdf,
                          );

                          titleController.dispose();
                          descriptionController.dispose();
                        },
                  child: Text(
                    saving
                        ? 'Saving...'
                        : isEditing
                        ? 'Update'
                        : 'Save',
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ==========================================
  // Save Notice with Optional Attached PDF
  // ==========================================

  Future<void> saveNotice({
    required String title,
    required String description,
    required String date,
    dynamic noticeId,
    PlatformFile? pdfFile,
  }) async {
    try {
      final bool isEditing = noticeId != null;

      final url = isEditing
          ? '$baseUrl/admin/notices/$noticeId'
          : '$baseUrl/admin/notices';

      final request = http.MultipartRequest('POST', Uri.parse(url));

      request.headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer ${widget.token}',
      });

      if (isEditing) {
        request.fields['_method'] = 'PUT';
      }

      request.fields['title'] = title;
      request.fields['description'] = description;
      request.fields['date'] = date;

      if (!isEditing) {
        request.fields['group_id'] = widget.group['id'].toString();
      }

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

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        showMessage(
          isEditing
              ? 'Notice updated successfully.'
              : 'Notice added successfully.',
        );

        await fetchNotices();
      } else {
        debugPrint('Notice save error: ${response.body}');
        showMessage('Failed to save notice.');
      }
    } catch (e) {
      debugPrint('Notice save exception: $e');
      showMessage('Could not connect to server.');
    }
  }

  // ==========================================
  // Delete Existing Notice Attachment
  // ==========================================

  Future<void> deletePdf(dynamic noticeId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete PDF'),
          content: const Text('Are you sure you want to delete this PDF?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/notices/$noticeId/pdf'),
        headers: headers,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage('PDF deleted successfully.');
        await fetchNotices();
      } else {
        debugPrint('PDF delete error: ${response.body}');
        showMessage('Failed to delete PDF.');
      }
    } catch (e) {
      if (!mounted) return;
      showMessage('Could not connect to server.');
    }
  }

  // ==========================================
  // Delete Complete Notice
  // ==========================================

  Future<void> deleteNotice(dynamic noticeId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Notice'),
          content: const Text('Are you sure you want to delete this notice?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/notices/$noticeId'),
        headers: headers,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage('Notice deleted successfully.');
        await fetchNotices();
      } else {
        debugPrint('Notice delete error: ${response.body}');
        showMessage('Failed to delete notice.');
      }
    } catch (e) {
      if (!mounted) return;
      showMessage('Could not connect to server.');
    }
  }

  // ==========================================
  // Notice Card
  // ==========================================

  Widget noticeCard(Map<String, dynamic> notice) {
    final bool hasPdf =
        notice['pdf_path'] != null && notice['pdf_path'].toString().isNotEmpty;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Colors.indigo,
          child: Icon(Icons.campaign, color: Colors.white),
        ),
        title: Text(
          notice['title']?.toString() ?? '',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(notice['description']?.toString() ?? ''),

              const SizedBox(height: 6),

              Text(
                'Date: ${notice['date'] ?? ''}',
                style: const TextStyle(color: Colors.indigo),
              ),

              const SizedBox(height: 8),

              if (hasPdf)
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  children: [
                    const Icon(Icons.picture_as_pdf, color: Colors.red),
                    const Text(
                      'PDF attached',
                      style: TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => deletePdf(notice['id']),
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
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              showNoticeDialog(notice: notice);
            } else if (value == 'delete') {
              deleteNotice(notice['id']);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit, color: Colors.indigo),
                  SizedBox(width: 8),
                  Text('Edit'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Delete Notice'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // Main UI
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notices'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                await Future.wait([fetchNotices(), fetchNoticePdfs()]);
              },
              child: ListView(
                children: [
                  noticePdfLibrarySection(),

                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text(
                      'Notice List',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  if (notices.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('No notices added yet.')),
                    )
                  else
                    ...notices.map(
                      (notice) => noticeCard(notice as Map<String, dynamic>),
                    ),

                  const SizedBox(height: 80),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        onPressed: () => showNoticeDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http_parser/http_parser.dart';
import 'package:intl/intl.dart';

import '../../../services/api_client.dart';

class InterventionUploadPage extends StatefulWidget {
  final int interventionId;
  final int courseId;
  final int collegeId;

  const InterventionUploadPage({
    super.key,
    required this.interventionId,
    required this.courseId,
    required this.collegeId,
  });

  @override
  State<InterventionUploadPage> createState() =>
      _InterventionUploadPageState();
}

class _InterventionUploadPageState extends State<InterventionUploadPage> {
  final Dio _dio = ApiClient().dio;

  File? _pdfFile;
  bool _uploading = false;

  int? _submissionId;
  String? _existingPdfUrl;

  DateTime _now = DateTime.now();

  String get _sessionDate => DateFormat('yyyy-MM-dd').format(_now);

  @override
  void initState() {
    super.initState();
    _fetchSubmission();
  }

  // ================= FETCH EXISTING =================
  Future<void> _fetchSubmission() async {
    try {
      final response = await _dio.get(
        '/session-submissions/',
        queryParameters: {
          'intervention': widget.interventionId,
          'course': widget.courseId,
          'college': widget.collegeId,
          'session_date': _sessionDate,
        },
      );

      final data = response.data;
      if (!mounted) return;

      if (data is Map && data.containsKey('results')) {
        final results = data['results'] as List;
        if (results.isNotEmpty) {
          final submission = results.firstWhere(
                (s) =>
            s['course'] == widget.courseId &&
                s['college'] == widget.collegeId,
            orElse: () => null,
          );
          if (submission != null) {
            setState(() {
              _submissionId = submission['id'];
              _existingPdfUrl = submission['trainer_attendance_pdf'];
            });
          }
        }
      }
    } on DioException catch (e) {
      debugPrint('❌ Fetch Error: ${e.response?.data}');
    }
  }

  // ================= PICK PDF =================
  Future<void> _pickPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (!mounted) return;

    if (result != null && result.files.single.path != null) {
      setState(() {
        _pdfFile = File(result.files.single.path!);
      });
    }
  }

  // ================= UPLOAD / PATCH =================
  Future<void> _uploadPdf() async {
    if (_pdfFile == null) {
      _showSnack('Please select a PDF file');
      return;
    }

    setState(() => _uploading = true);

    try {
      final formData = FormData.fromMap({
        'session_date': _sessionDate,
        if (_submissionId == null) ...{
          'intervention': widget.interventionId,
          'course': widget.courseId,
          'college': widget.collegeId,
        },
        'trainer_attendance_pdf': await MultipartFile.fromFile(
          _pdfFile!.path,
          filename: _pdfFile!.path.split('/').last,
          contentType: MediaType('application', 'pdf'),
        ),
      });

      Response response;
      if (_submissionId == null) {
        response = await _dio.post('/session-submissions/', data: formData);
        if (!mounted) return;
        setState(() => _submissionId = response.data['id']);
      } else {
        response =
        await _dio.patch('/session-submissions/$_submissionId/', data: formData);
      }

      debugPrint('✅ Upload Response: ${response.data}');
      if (!mounted) return;

      _showSnack(_submissionId != null
          ? 'PDF updated successfully'
          : 'PDF uploaded successfully');

      Navigator.pop(context, true);
    } on DioException catch (e) {
      debugPrint('❌ Upload Error: ${e.response?.data}');
      if (!mounted) return;
      _showSnack(e.response?.data.toString() ?? 'Upload failed');
    } finally {
      if (!mounted) return;
      setState(() => _uploading = false);
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    final fileName = _pdfFile?.path.split('/').last;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload Intervention PDF'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // ---------- PDF PICKER CARD ----------
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.picture_as_pdf,
                      size: 70,
                      color: _pdfFile == null ? Colors.grey : Colors.red,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      fileName ?? 'No PDF selected',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _pdfFile == null ? Colors.grey : Colors.green,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          icon: Icon(
                            _pdfFile == null ? Icons.attach_file : Icons.refresh,
                          ),
                          label: Text(
                            _pdfFile == null ? 'Select PDF' : 'Change PDF',
                          ),
                          onPressed: _pickPdf,
                        ),
                        if (_pdfFile != null) ...[
                          const SizedBox(width: 12),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            label: const Text('Remove'),
                            onPressed: () {
                              if (!mounted) return;
                              setState(() => _pdfFile = null);
                            },
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ---------- EXISTING PDF ----------
            if (_existingPdfUrl != null) ...[
              const SizedBox(height: 20),
              const Text(
                'Existing PDF uploaded',
                style: TextStyle(
                    color: Colors.blue, fontWeight: FontWeight.w600, fontSize: 16),
              ),
              TextButton(
                onPressed: () {
                  debugPrint('Open existing PDF: $_existingPdfUrl');
                },
                child: const Text('View PDF'),
              ),
            ],

            const SizedBox(height: 30),

            // ---------- UPLOAD BUTTON ----------
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _uploading ? null : _uploadPdf,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _uploading
                      ? const Row(
                    key: ValueKey('loading'),
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 12),
                      Text('Uploading...', style: TextStyle(fontSize: 16)),
                    ],
                  )
                      : Text(
                    _submissionId != null ? 'Update PDF' : 'Upload PDF',
                    key: const ValueKey('upload'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
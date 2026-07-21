import 'dart:io';

import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http_parser/http_parser.dart';
import 'package:intl/intl.dart';

import '../../../services/api_client.dart';

class AttendanceUploadPage extends StatefulWidget {
  final int sessionId;
  final int courseId;
  final int collegeId;

  const AttendanceUploadPage({
    super.key,
    required this.sessionId,
    required this.courseId,
    required this.collegeId,
  });

  @override
  State<AttendanceUploadPage> createState() => _AttendanceUploadPageState();
}

class _AttendanceUploadPageState extends State<AttendanceUploadPage> {
  final Dio _dio = ApiClient().dio;

  File? _attendancePdf;
  bool _uploading = false;

  int? _submissionId; // Existing submission ID
  String? _existingPdfUrl;

  DateTime _now = DateTime.now();

  // ✅ SESSION DATE (YYYY-MM-DD)
  String get _sessionDate => DateFormat('yyyy-MM-dd').format(_now);

  @override
  void initState() {
    super.initState();
    _fetchSubmission();
  }

  // ================= FETCH EXISTING ATTENDANCE =================
  Future<void> _fetchSubmission() async {
    try {
      final response = await _dio.get(
        '/session-submissions/',
        queryParameters: {
          'session': widget.sessionId,
          'course': widget.courseId,
          'college': widget.collegeId,
          'session_date': _sessionDate,
        },
      );

      final data = response.data;
      if (data is Map && data.containsKey('results')) {
        final results = data['results'] as List;
        if (results.isNotEmpty) {
          // Pick the first matching submission
          final submission = results.firstWhere(
                (s) =>
            s['course'] == widget.courseId &&
                s['college'] == widget.collegeId &&
                s['session_date'] == _sessionDate,
            orElse: () => null,
          );
          if (submission != null) {
            setState(() {
              _submissionId = submission['id'];
              _existingPdfUrl = submission['student_attendance_pdf'];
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

    if (result != null && result.files.single.path != null) {
      setState(() {
        _attendancePdf = File(result.files.single.path!);
      });
    }
  }

  // ================= UPLOAD / PATCH ATTENDANCE =================
  Future<void> _uploadAttendance() async {
    if (_attendancePdf == null) {
      _showSnack('Please select attendance PDF');
      return;
    }

    setState(() => _uploading = true);

    try {
      Response response;

      if (_submissionId != null) {
        // ✅ PATCH existing submission
        final formData = FormData.fromMap({
          'student_attendance_pdf': await MultipartFile.fromFile(
            _attendancePdf!.path,
            filename: _attendancePdf!.path.split('/').last,
            contentType: MediaType('application', 'pdf'),
          ),
          'session_date': _sessionDate, // required by backend
        });

        response = await _dio.patch(
          '/session-submissions/$_submissionId/',
          data: formData,
        );
      } else {
        // ✅ POST new submission
        final formData = FormData.fromMap({
          'session': widget.sessionId,
          'course': widget.courseId,
          'college': widget.collegeId,
          'session_date': _sessionDate,
          'student_attendance_pdf': await MultipartFile.fromFile(
            _attendancePdf!.path,
            filename: _attendancePdf!.path.split('/').last,
            contentType: MediaType('application', 'pdf'),
          ),
        });

        response = await _dio.post(
          '/session-submissions/',
          data: formData,
        );
      }

      debugPrint('✅ Attendance Upload Response: ${response.data}');
      if (!mounted) return;

      _showSnack(_submissionId != null
          ? 'Attendance updated successfully'
          : 'Attendance uploaded successfully');
      Navigator.pop(context);
    } on DioException catch (e) {
      debugPrint('❌ Upload Error: ${e.response?.data}');
      _showSnack(e.response?.data.toString() ?? 'Attendance upload failed');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Upload'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _filePickerCard(),
            if (_existingPdfUrl != null) ...[
              const SizedBox(height: 20),
              const Text(
                'Existing Attendance PDF uploaded',
                style: TextStyle(color: Colors.blue, fontWeight: FontWeight.w600),
              ),
              TextButton(
                onPressed: () {
                  debugPrint('View existing PDF: $_existingPdfUrl');
                  // TODO: Open PDF in browser or preview
                },
                child: const Text('View PDF'),
              ),
            ],
            const Spacer(),
            _uploadButton(),
          ],
        ),
      ),
    );
  }

  // ================= FILE PICKER CARD =================
  Widget _filePickerCard() {
    final fileName = _attendancePdf != null
        ? _attendancePdf!.path.split('/').last
        : null;

    return Card(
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
              color: _attendancePdf == null ? Colors.grey : Colors.red,
            ),
            const SizedBox(height: 16),
            Text(
              fileName ?? 'No attendance PDF selected',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: _attendancePdf == null ? Colors.grey : Colors.green,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  icon: Icon(_attendancePdf == null ? Icons.attach_file : Icons.refresh),
                  label: Text(_attendancePdf == null ? 'Select PDF' : 'Change PDF'),
                  onPressed: _pickPdf,
                ),
                if (_attendancePdf != null) ...[
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    label: const Text('Remove'),
                    onPressed: () {
                      setState(() => _attendancePdf = null);
                    },
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ================= UPLOAD BUTTON =================
  Widget _uploadButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _uploading ? null : _uploadAttendance,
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
              Text('Uploading...'),
            ],
          )
              : Text(
            _submissionId != null ? 'Update Attendance' : 'Upload Attendance',
            key: const ValueKey('upload'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}

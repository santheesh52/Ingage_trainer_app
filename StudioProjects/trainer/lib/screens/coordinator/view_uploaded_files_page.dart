import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../services/api_client.dart';

class UploadedFile {
  final int id;
  final String course;
  final String trainer;
  final String teamLead;
  final String college;
  final String sessionDate;
  final String? inTimePhoto;
  final String? outTimePhoto;
  final List<String> studentPhotos;
  final String? interventionSheet;
  final String? attendanceSheet;

  UploadedFile({
    required this.id,
    required this.course,
    required this.trainer,
    required this.teamLead,
    required this.college,
    required this.sessionDate,
    this.inTimePhoto,
    this.outTimePhoto,
    this.studentPhotos = const [],
    this.interventionSheet,
    this.attendanceSheet,
  });

  factory UploadedFile.fromJson(Map<String, dynamic> json) {
    final photos = json['student_photos'] ?? [];

    return UploadedFile(
      id: json['id'] ?? 0,
      course: json['course_name'] ?? '',
      trainer: json['trainer_username'] ?? '',
      teamLead: json['incharge'] ?? '',
      college: json['college_name'] ?? '',
      sessionDate: json['session_date'] ?? '',
      inTimePhoto: json['intime_photo'],
      outTimePhoto: json['outtime_photo'],
      studentPhotos:
      photos.map<String>((e) => e['photo'].toString()).toList(),
      interventionSheet: json['student_attendance_pdf'],
      attendanceSheet: json['trainer_attendance_pdf'],
    );
  }
}

class ViewUploadedFilesPage extends StatefulWidget {
  const ViewUploadedFilesPage({super.key});

  @override
  State<ViewUploadedFilesPage> createState() => _ViewUploadedFilesPageState();
}

class _ViewUploadedFilesPageState extends State<ViewUploadedFilesPage> {

  static const Color primaryColor = Color(0xFF00C896);

  /// API CLIENT (WITH AUTH)
  final Dio apiDio = ApiClient().dio;

  /// PUBLIC CLIENT (NO AUTH) → S3 DOWNLOADS
  final Dio publicDio = Dio();

  bool loading = true;

  List<UploadedFile> allFiles = [];
  List<UploadedFile> filteredFiles = [];

  @override
  void initState() {
    super.initState();
    _fetchFiles();
  }

  /// ================= FETCH FILES =================

  Future<void> _fetchFiles() async {
    try {
      debugPrint("📡 Fetching uploaded files...");

      final res = await apiDio.get('/session-submissions/');

      debugPrint("✅ API Response: ${res.statusCode}");

      final List data = res.data['results'] ?? [];

      debugPrint("📦 Records received: ${data.length}");

      allFiles = data.map((e) => UploadedFile.fromJson(e)).toList();

      filteredFiles = List.from(allFiles);

    } catch (e) {
      debugPrint("❌ API Error: $e");
      _showSnackBar("Failed to fetch files");
    }

    setState(() {
      loading = false;
    });
  }

  /// ================= URL FIX =================

  String _resolveUrl(String url) {

    if (url.contains("amazonaws.com")) {
      return url;
    }

    if (url.startsWith("http")) {
      return url;
    }

    return "${apiDio.options.baseUrl}$url";
  }

  /// ================= PERMISSION =================

  Future<bool> _requestPermission() async {

    debugPrint("🔐 Requesting storage permission");

    if (Platform.isAndroid) {

      if (await Permission.manageExternalStorage.isGranted) {
        return true;
      }

      var status = await Permission.manageExternalStorage.request();

      debugPrint("📋 Permission status: $status");

      if (status.isGranted) return true;

      if (status.isPermanentlyDenied) {
        openAppSettings();
      }

      return false;
    }

    return true;
  }

  /// ================= DOWNLOAD =================

  Future<void> _downloadFile(String url) async {

    try {

      debugPrint("⬇️ Download clicked");

      if (!await _requestPermission()) {
        _showSnackBar("Permission denied");
        return;
      }

      final resolvedUrl = _resolveUrl(url);

      debugPrint("🌐 Download URL: $resolvedUrl");

      final fileName = Uri.parse(resolvedUrl).pathSegments.last;

      Directory directory;

      if (Platform.isAndroid) {
        directory = Directory("/storage/emulated/0/Download");
      } else {
        directory = await getApplicationDocumentsDirectory();
      }

      if (!directory.existsSync()) {
        directory.createSync(recursive: true);
      }

      final filePath = "${directory.path}/$fileName";

      debugPrint("💾 Saving to: $filePath");

      await publicDio.download(
        resolvedUrl,
        filePath,
        options: Options(headers: {}),
        onReceiveProgress: (received, total) {


            final progress = (received / total * 100).toStringAsFixed(0);

            debugPrint("📥 Download progress: $progress%");

        },
      );

      debugPrint("✅ Download completed");

      _showSnackBar("Downloaded to Downloads folder ${filePath}");

    } catch (e) {

      debugPrint("❌ Download error: $e");

      _showSnackBar("Download failed");
    }
  }

  /// ================= IMAGE PREVIEW =================

  void _previewImage(String url) {

    showDialog(
      context: context,
      builder: (_) => Dialog(
        child: InteractiveViewer(
          child: Image.network(
            _resolveUrl(url),
            errorBuilder: (_, __, ___) =>
            const Icon(Icons.broken_image, size: 100),
          ),
        ),
      ),
    );
  }

  /// ================= SAFE IMAGE =================

  Widget _safeImage(String url, {double size = 60}) {

    return Image.network(
      _resolveUrl(url),
      width: size,
      height: size,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {

        if (progress == null) return child;

        return const SizedBox(
          width: 40,
          height: 40,
          child: Center(child: CircularProgressIndicator()),
        );
      },
      errorBuilder: (context, error, stackTrace) {

        debugPrint("❌ Image error: $error");

        return Container(
          width: size,
          height: size,
          color: Colors.grey,
          child: const Icon(Icons.broken_image),
        );
      },
    );
  }

  /// ================= FILE ROW =================

  Widget _fileRow(String label, String url, {bool isImage = true}) {

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [

          Expanded(
            child: Text(label,
                style: const TextStyle(color: Colors.white70)),
          ),

          if (isImage)
            GestureDetector(
              onTap: () => _previewImage(url),
              child: _safeImage(url),
            ),

          IconButton(
            icon: const Icon(Icons.download, color: primaryColor),
            onPressed: () => _downloadFile(url),
          )
        ],
      ),
    );
  }

  /// ================= STUDENT GRID =================

  Widget _studentGrid(List<String> photos) {

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: photos.length,
      gridDelegate:
      const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 6,
        mainAxisSpacing: 6,
      ),
      itemBuilder: (_, i) {

        final url = photos[i];

        return GestureDetector(
          onTap: () => _previewImage(url),
          onLongPress: () => _downloadFile(url),
          child: _safeImage(url, size: 100),
        );
      },
    );
  }

  /// ================= FILE CARD =================

  Widget _fileCard(UploadedFile file) {

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Text(file.course,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold)),

            const SizedBox(height: 8),

            Text("Trainer: ${file.trainer}",
                style: const TextStyle(color: Colors.white70)),

            Text("College: ${file.college}",
                style: const TextStyle(color: Colors.white70)),

            Text("Date: ${file.sessionDate}",
                style: const TextStyle(color: Colors.white70)),

            const SizedBox(height: 10),

            if (file.inTimePhoto != null)
              _fileRow("In-Time Photo", file.inTimePhoto!),

            if (file.outTimePhoto != null)
              _fileRow("Out-Time Photo", file.outTimePhoto!),

            if (file.interventionSheet != null)
              _fileRow("Intervention PDF", file.interventionSheet!,
                  isImage: false),

            if (file.attendanceSheet != null)
              _fileRow("Attendance PDF", file.attendanceSheet!,
                  isImage: false),

            if (file.studentPhotos.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text("Student Photos",
                  style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 6),
              _studentGrid(file.studentPhotos)
            ]
          ],
        ),
      ),
    );
  }

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  /// ================= UI =================

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: loading
              ? const Center(
              child: CircularProgressIndicator(
                color: primaryColor,
              ))
              : GridView.builder(
            itemCount: filteredFiles.length,
            gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 0.75,
            ),
            itemBuilder: (_, i) =>
                _fileCard(filteredFiles[i]),
          ),
        ),
      ),
    );
  }
}

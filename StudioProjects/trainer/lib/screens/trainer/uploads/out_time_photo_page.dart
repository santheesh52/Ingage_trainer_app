import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http_parser/http_parser.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

import '../../../services/api_client.dart';

class OutTimePhotoPage extends StatefulWidget {
  final int courseId;
  final int collegeId;
  final int trainerId;

  const OutTimePhotoPage({
    super.key,
    required this.courseId,
    required this.collegeId,
    required this.trainerId,
  });

  @override
  State<OutTimePhotoPage> createState() => _OutTimePhotoPageState();
}

class _OutTimePhotoPageState extends State<OutTimePhotoPage> {
  final Dio _dio = ApiClient().dio;
  final ImagePicker _picker = ImagePicker();
  final GlobalKey _previewKey = GlobalKey();

  File? _photo;
  bool _uploading = false;
  bool _locationFetched = false;

  int? _submissionId;
  DateTime? _originalSessionDate;

  Timer? _timer;
  DateTime _now = DateTime.now();
  final DateTime _currentSessionDate = DateTime.now();

  double? _lat;
  double? _lng;
  String _address = 'Fetching location...';

  @override
  void initState() {
    super.initState();
    _startClock();
    _fetchLocation();
    _fetchExistingSubmission();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ---------------- CLOCK ----------------
  void _startClock() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  // ---------------- LOCATION ----------------
  Future<void> _fetchLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(() => _address = 'Location service disabled');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() => _address = 'Location permission denied');
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      _lat = position.latitude;
      _lng = position.longitude;

      final placemarks = await placemarkFromCoordinates(_lat!, _lng!);
      final p = placemarks.first;

      setState(() {
        _address =
        '${p.street ?? ''}, ${p.locality ?? ''}, ${p.administrativeArea ?? ''}, ${p.country ?? ''}';
        _locationFetched = true;
      });
    } catch (_) {
      setState(() => _address = 'Address unavailable');
    }
  }

  // ---------------- FETCH EXISTING SUBMISSION ----------------
  Future<void> _fetchExistingSubmission() async {
    try {
      final res = await _dio.get(
        '/session-submissions/',
        queryParameters: {
          'course': widget.courseId,
          'college': widget.collegeId,
          'trainer': widget.trainerId,
          'session_date': DateFormat('yyyy-MM-dd').format(_currentSessionDate),
        },
      );

      final data = res.data;
      if (data is Map && data['results'] is List && data['results'].isNotEmpty) {
        final existing = data['results'][0];
        _submissionId = existing['id'];
        _originalSessionDate = DateTime.parse(existing['session_date']);
        debugPrint('Existing submission found: $_submissionId');
      }
    } catch (e) {
      _submissionId = null;
      _originalSessionDate = _currentSessionDate;
    }
  }

  // ---------------- CAMERA ----------------
  Future<void> _capturePhoto() async {
    final XFile? picked =
    await _picker.pickImage(source: ImageSource.camera, imageQuality: 85);

    if (picked != null) {
      setState(() => _photo = File(picked.path));
    }
  }

  // ---------------- UI IMAGE CAPTURE ----------------
  Future<File> _captureUiImage() async {
    final boundary =
    _previewKey.currentContext!.findRenderObject() as RenderRepaintBoundary;

    final ui.Image image = await boundary.toImage(pixelRatio: 3);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final bytes = byteData!.buffer.asUint8List();

    final dir = await Directory.systemTemp.createTemp();
    final file = File('${dir.path}/outtime_photo.png');
    await file.writeAsBytes(bytes);
    return file;
  }

  // ---------------- UPLOAD ----------------
  Future<void> _uploadPhoto() async {
    if (_photo == null) {
      _showMessage('No photo captured');
      return;
    }
    if (!_locationFetched) {
      _showMessage('Location not available');
      return;
    }

    setState(() => _uploading = true);

    try {
      final finalImage = await _captureUiImage();
      final sessionDate = _originalSessionDate ?? _currentSessionDate;

      final formData = FormData.fromMap({
        'course': widget.courseId,
        'college': widget.collegeId,
        'trainer': widget.trainerId,
        'session_date': DateFormat('yyyy-MM-dd').format(sessionDate),
        'outtime_photo': await MultipartFile.fromFile(
          finalImage.path,
          contentType: MediaType('image', 'png'),
        ),
      });

      if (_submissionId == null) {
        final res = await _dio.post('/session-submissions/', data: formData);
        _submissionId = res.data['id'];
      } else {
        await _dio.patch('/session-submissions/$_submissionId/', data: formData);
      }

      if (!mounted) return;
      _showMessage('Out-Time Photo saved successfully');
      Navigator.pop(context, true);
    } catch (e) {
      _showMessage('Upload failed: $e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  // ---------------- MAP ----------------
  Widget _mapPreview() {
    if (_lat == null || _lng == null) return _mapFallback();

    return Image.network(
      'https://staticmap.openstreetmap.de/staticmap.php'
          '?center=$_lat,$_lng&zoom=15&size=150x150&markers=$_lat,$_lng,red-pushpin',
      width: 80,
      height: 80,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _mapFallback(),
    );
  }

  Widget _mapFallback() {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: Colors.grey.shade800,
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Icon(Icons.location_on, color: Colors.white),
    );
  }

  // ---------------- WATERMARK ----------------
  Widget _watermark() {
    final textStyle = const TextStyle(
      color: Colors.white,
      fontSize: 18,
      fontWeight: FontWeight.bold,
    );
    final subTextStyle = const TextStyle(
      color: Colors.white70,
      fontSize: 18,
    );

    final dayOfWeek = DateFormat('EEEE').format(_now);
    final formattedDate = DateFormat('dd MMM yyyy • hh:mm a').format(_now);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: Colors.black.withValues(alpha: 0.6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 4),
          Text(_address, style: textStyle),
          const SizedBox(height: 2),
          Text(dayOfWeek, style: textStyle),
          Text("Lat ${_lat?.toStringAsFixed(5)} | Long ${_lng?.toStringAsFixed(5)}",
              style: subTextStyle),
          const SizedBox(height: 2),
          Text(formattedDate, style: subTextStyle),
        ],
      ),
    );
  }

  // ---------------- UI ----------------
  @override
  Widget build(BuildContext context) {
    final isSubmitEnabled = _photo != null && _locationFetched && !_uploading;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: const Text("Out-Time Photo"),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xff0f2027), Color(0xff2c5364)],
            ),
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xfff5f7fa), Color(0xffe4ecf7)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 110),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(25),
                  child: _photo != null
                      ? RepaintBoundary(
                    key: _previewKey,
                    child: Stack(
                      children: [
                        Positioned.fill(
                            child: Image.file(_photo!, fit: BoxFit.cover)),
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: _watermark(),
                        ),
                      ],
                    ),
                  )
                      : const Center(
                    child: Icon(Icons.camera_alt_outlined,
                        size: 80, color: Colors.grey),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: _capturePhoto,
              child: Container(
                height: 70,
                width: 70,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient:
                  LinearGradient(colors: [Color(0xff00c6ff), Color(0xff0072ff)]),
                ),
                child: const Icon(Icons.camera_alt, color: Colors.white),
              ),
            ),
            const SizedBox(height: 25),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: isSubmitEnabled ? _uploadPhoto : null,
                  child: _uploading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(_submissionId == null
                      ? "Submit Out-Time"
                      : "Update Out-Time"),
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}

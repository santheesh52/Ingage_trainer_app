import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http_parser/http_parser.dart';

import '../../../services/api_client.dart';

class StudentPhotoPage extends StatefulWidget {
  final int trainerId;
  final int courseId;
  final int collegeId;
  final int? teamLeadId;

  const StudentPhotoPage({
    super.key,
    required this.trainerId,
    required this.courseId,
    required this.collegeId,
    this.teamLeadId,
  });

  @override
  State<StudentPhotoPage> createState() => _StudentPhotoPageState();
}

class _StudentPhotoPageState extends State<StudentPhotoPage> {
  final Dio _dio = ApiClient().dio;
  final ImagePicker _picker = ImagePicker();

  static const int maxPhotos = 4;
  final List<File> _photos = [];
  final List<GlobalKey> _previewKeys = [];

  int? _submissionId;
  int? _teamLeadId;
  double? _latitude;
  double? _longitude;
  String _address = 'Fetching location...';
  String? _sessionDateString; // original session_date from API

  bool _locationFetched = false;
  bool _uploading = false;

  Timer? _timer;
  DateTime _currentTime = DateTime.now();
  late final DateTime _sessionDate;

  @override
  void initState() {
    super.initState();
    _sessionDate = DateTime.now();
    _teamLeadId = widget.teamLeadId;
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
      if (mounted) setState(() => _currentTime = DateTime.now());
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

      _latitude = position.latitude;
      _longitude = position.longitude;

      final placemarks = await placemarkFromCoordinates(_latitude!, _longitude!);
      final place = placemarks.first;

      setState(() {
        _address =
        '${place.street ?? ''}, ${place.locality ?? ''}, ${place.administrativeArea ?? ''}, ${place.country ?? ''}';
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
          'trainer': widget.trainerId,
          'course': widget.courseId,
          'college': widget.collegeId,
          'session_date': DateFormat('yyyy-MM-dd').format(_sessionDate),
        },
      );

      final data = res.data;
      if (data is Map && data['results'] is List && data['results'].isNotEmpty) {
        final existing = data['results'][0];
        _submissionId = existing['id'];
        _teamLeadId = existing['team_lead'] != null
            ? int.tryParse(existing['team_lead'].toString())
            : widget.teamLeadId;

        _sessionDateString = existing['session_date']; // store original session_date
        debugPrint('Existing submission: $_submissionId, teamLeadId: $_teamLeadId, date: $_sessionDateString');
      }
    } catch (_) {
      _submissionId = null;
      _teamLeadId = widget.teamLeadId;
      _sessionDateString = null;
    }
  }

  // ---------------- CAPTURE PHOTO ----------------
  Future<void> _capturePhoto() async {
    if (_photos.length >= maxPhotos) {
      _showMessage('Maximum of 4 photos allowed.');
      return;
    }

    final XFile? picked =
    await _picker.pickImage(source: ImageSource.camera, imageQuality: 85);

    if (picked != null) {
      setState(() {
        _photos.add(File(picked.path));
        _previewKeys.add(GlobalKey());
      });
    }
  }

  void _removePhoto(int index) {
    setState(() {
      _photos.removeAt(index);
      _previewKeys.removeAt(index);
    });
  }

  // ---------------- CAPTURE UI IMAGE WITH WATERMARK ----------------
  Future<File> _captureUiImage(int index) async {
    final boundary =
    _previewKeys[index].currentContext!.findRenderObject() as RenderRepaintBoundary;

    final ui.Image image = await boundary.toImage(pixelRatio: 3);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final bytes = byteData!.buffer.asUint8List();

    final tempDir = await Directory.systemTemp.createTemp();
    final file = File('${tempDir.path}/student_photo_$index.png');
    await file.writeAsBytes(bytes);
    return file;
  }

  // ---------------- UPLOAD ----------------
  Future<void> _submit() async {
    if (_photos.length != maxPhotos) {
      _showMessage('Please capture exactly 4 photos.');
      return;
    }

    if (!_locationFetched) {
      _showMessage('Location not available.');
      return;
    }

    setState(() => _uploading = true);

    try {
      FormData formData = FormData();

      // Include fields
      formData.fields.addAll([
        MapEntry('trainer', widget.trainerId.toString()),
        MapEntry('course', widget.courseId.toString()),
        MapEntry('college', widget.collegeId.toString()),
        MapEntry(
          'session_date',
          _submissionId == null
              ? DateFormat('yyyy-MM-dd').format(_sessionDate)
              : _sessionDateString!, // original session_date on PATCH
        ),
        if (_teamLeadId != null) MapEntry('team_lead', _teamLeadId.toString()),
      ]);

      // Add photos
      for (int i = 0; i < _photos.length; i++) {
        final file = await _captureUiImage(i);
        formData.files.add(MapEntry(
          'student_photos',
          await MultipartFile.fromFile(
            file.path,
            filename: 'student_photo_$i.png',
            contentType: MediaType('image', 'png'),
          ),
        ));
      }

      if (_submissionId == null) {
        final res = await _dio.post('/session-submissions/', data: formData);
        _submissionId = res.data['id'];
      if (mounted) _showMessage('Photos submitted successfully.');
      } else {
        await _dio.patch('/session-submissions/$_submissionId/', data: formData);
      if (mounted) _showMessage('Photos updated successfully.');
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _showMessage('Submission failed: $e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  // ---------------- MAP PREVIEW ----------------
  Widget _mapPreview() {
    if (_latitude == null || _longitude == null) return _mapFallback();

    return Image.network(
      'https://staticmap.openstreetmap.de/staticmap.php'
          '?center=$_latitude,$_longitude&zoom=15&size=100x100&markers=$_latitude,$_longitude,red-pushpin',
      width: 50,
      height: 50,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _mapFallback(),
    );
  }

  Widget _mapFallback() {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: Colors.grey.shade800,
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Icon(Icons.location_on, color: Colors.white),
    );
  }

  // ---------------- PHOTO WATERMARK ----------------
  Widget _photoOverlay(File photo, int index) {
    return RepaintBoundary(
      key: _previewKeys[index],
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.file(photo, fit: BoxFit.cover),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(12),
              color: Colors.black.withValues(alpha: 0.6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _address,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Lat: ${_latitude?.toStringAsFixed(5)} | Lng: ${_longitude?.toStringAsFixed(5)}',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('EEEE, dd MMM yyyy • hh:mm a').format(_currentTime),
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- UI ----------------
  @override
  Widget build(BuildContext context) {
    final isSubmitEnabled = _photos.length == maxPhotos && _locationFetched && !_uploading;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: const Text("Student Photo Submission"),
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
              child: GridView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                ),
                itemCount: maxPhotos,
                itemBuilder: (context, index) {
                  return index < _photos.length
                      ? Stack(
                    children: [
                      _photoOverlay(_photos[index], index),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: GestureDetector(
                          onTap: () => _removePhoto(index),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.7),
                              shape: BoxShape.circle,
                            ),
                            padding: const EdgeInsets.all(4),
                            child: const Icon(Icons.close, size: 18, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  )
                      : GestureDetector(
                    onTap: _capturePhoto,
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.teal, width: 2),
                        borderRadius: BorderRadius.circular(16),
                        color: Colors.white,
                      ),
                      child: const Center(
                        child: Icon(Icons.camera_alt, size: 36, color: Colors.teal),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: isSubmitEnabled ? _submit : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff0072ff),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _uploading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                    _submissionId == null ? 'Submit Photos' : 'Update Photos',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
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

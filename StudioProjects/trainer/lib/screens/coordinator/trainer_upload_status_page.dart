import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../../services/api_client.dart';
import '../../models/trainer_task_status_model.dart';
import '../../widgets/custom_loader.dart';
import '../auth/login_page.dart';

class TrainerUploadStatusPage extends StatefulWidget {
  const TrainerUploadStatusPage({super.key});

  @override
  State<TrainerUploadStatusPage> createState() =>
      _TrainerUploadStatusPageState();
}

class _TrainerUploadStatusPageState extends State<TrainerUploadStatusPage>
    with SingleTickerProviderStateMixin {

  final Dio dio = ApiClient().dio;

  AnimationController? _bgController;

  bool loading = false;

  List<Map<String, dynamic>> courses = [];
  List<Map<String, dynamic>> mappings = [];

  String? selectedCourseTitle;
  String? selectedCourseId;

  String? selectedTeamLead;
  String? selectedTrainer;
  String? selectedCollege;

  List<String> teamLeads = [];
  List<String> trainers = [];
  List<String> colleges = [];

  List<TrainerTaskStatusModel> trainerTasks = [];

  static const Color primaryColor = Color(0xFF00C896);

  @override
  void initState() {
    super.initState();

    _bgController =
    AnimationController(vsync: this, duration: const Duration(seconds: 8))
      ..repeat(reverse: true);

    fetchCourses();
  }

  @override
  void dispose() {
    _bgController?.dispose();
    super.dispose();
  }

  /// BACK BUTTON
  Future<bool> _onBackPressed() async {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
    return false;
  }

  /// ANIMATED BACKGROUND
  Widget _animatedBackground() {
    return AnimatedBuilder(
      animation: _bgController!,
      builder: (_, __) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1 + _bgController!.value * 2, -1),
              end: Alignment(1 - _bgController!.value * 2, 1),
              colors: const [
                Color(0xFF0F2027),
                Color(0xFF203A43),
                Color(0xFF2C5364),
              ],
            ),
          ),
        );
      },
    );
  }

  /// GLASS CARD
  Widget _glassContainer({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Colors.white.withValues(alpha: 0.08),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: child,
        ),
      ),
    );
  }

  /// DROPDOWN
  Widget _dropdown(
      String label, List<String> data, String? value, Function(String?) onChange) {
    return DropdownButtonFormField<String>(
      value: data.contains(value) ? value : null,
      isExpanded: true,
      dropdownColor: Colors.black87,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Colors.black26,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
      items: data
          .map((e) => DropdownMenuItem(
        value: e,
        child: Text(e, overflow: TextOverflow.ellipsis),
      ))
          .toList(),
      onChanged: onChange,
    );
  }

  /// FETCH COURSES
  Future<void> fetchCourses() async {
    try {
      debugPrint("Fetching Courses...");

      final res = await dio.get("/courses/");

      debugPrint("COURSE API STATUS: ${res.statusCode}");
      debugPrint("COURSE API DATA: ${res.data}");

      courses = List<Map<String, dynamic>>.from(res.data['results']);

      debugPrint("Total Courses: ${courses.length}");

      setState(() {});
    } catch (e) {
      debugPrint("Course Fetch Error: $e");
    }
  }

  /// COURSE SELECTED
  Future<void> onCourseSelected(String? title) async {

    if (title == null) return;

    selectedCourseTitle = title;

    final course =
    courses.firstWhere((element) => element['title'] == title);

    selectedCourseId = course['id'].toString();

    debugPrint("Selected Course Title: $selectedCourseTitle");
    debugPrint("Selected Course ID: $selectedCourseId");

    try {

      final res = await dio.get(
        "/course-trainer-mapping/",
        queryParameters: {"course": selectedCourseId},
      );

      debugPrint("Mapping API STATUS: ${res.statusCode}");
      debugPrint("Mapping API DATA: ${res.data}");

      List results = res.data['results'] ?? [];

      debugPrint("Total Mapping Results: ${results.length}");

      /// Safety filter
      mappings = results
          .where((e) => e['course'].toString() == selectedCourseId)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

      debugPrint("Filtered Mapping Count: ${mappings.length}");

      if (mappings.isEmpty) {

        debugPrint("❌ Course Not Mapped");

        teamLeads = [];
        trainers = [];
        colleges = [];

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Course Not Mapped")),
        );

        setState(() {});
        return;
      }

      teamLeads = mappings
          .map((e) => e['trainer_incharge_name'].toString())
          .toSet()
          .toList();

      trainers =
          mappings.map((e) => e['trainer_name'].toString()).toSet().toList();

      colleges = mappings
          .expand((e) => (e['college_names'] as List).map((c) => c.toString()))
          .toSet()
          .toList();

      debugPrint("Team Leads: $teamLeads");
      debugPrint("Trainers: $trainers");
      debugPrint("Colleges: $colleges");

      selectedTeamLead = null;
      selectedTrainer = null;
      selectedCollege = null;

      setState(() {});

    } catch (e) {

      debugPrint("Mapping Fetch Error: $e");

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to load mappings")),
      );
    }
  }

  /// LOAD DATA
  Future<void> loadFilteredData() async {

    debugPrint("Load Button Clicked");

    if (selectedCourseTitle == null ||
        selectedTeamLead == null ||
        selectedTrainer == null ||
        selectedCollege == null) {

      debugPrint("Filter missing");

      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please select all filters")));

      return;
    }

    debugPrint("Filters Selected:");
    debugPrint("Course: $selectedCourseTitle");
    debugPrint("Team Lead: $selectedTeamLead");
    debugPrint("Trainer: $selectedTrainer");
    debugPrint("College: $selectedCollege");

    setState(() => loading = true);

    await Future.delayed(const Duration(seconds: 1));

    trainerTasks = [
      TrainerTaskStatusModel(
        trainerId: "T101",
        trainerName: selectedTrainer!,
        loginPhotoUploaded: true,
        studentPhotoUploaded: false,
        interventionUploaded: true,
        attendanceUploaded: false,
        outTimePhotoUploaded: true,
      )
    ];

    setState(() => loading = false);
  }

  /// STATUS ICON
  Widget statusBox(String label, bool uploaded) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          uploaded ? Icons.check_circle : Icons.cancel,
          color: uploaded ? Colors.green : Colors.red,
          size: 26,
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.white)),
      ],
    );
  }

  /// TRAINER CARD
  Widget trainerCard(TrainerTaskStatusModel t) {
    return _glassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "${t.trainerName} (${t.trainerId})",
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              statusBox("Login", t.loginPhotoUploaded),
              statusBox("Student", t.studentPhotoUploaded),
              statusBox("Intervention", t.interventionUploaded),
              statusBox("Attendance", t.attendanceUploaded),
              statusBox("OutTime", t.outTimePhotoUploaded),
            ],
          ),
        ],
      ),
    );
  }

  /// FILTER UI
  Widget filterSection() {
    return LayoutBuilder(builder: (context, constraints) {

      bool desktop = constraints.maxWidth > 900;

      return Wrap(
        spacing: 20,
        runSpacing: 20,
        children: [

          SizedBox(
            width: desktop ? 250 : double.infinity,
            child: _dropdown(
              "Course",
              courses.map((e) => e['title'].toString()).toList(),
              selectedCourseTitle,
              onCourseSelected,
            ),
          ),

          SizedBox(
            width: desktop ? 250 : double.infinity,
            child: _dropdown(
              "Team Lead",
              teamLeads,
              selectedTeamLead,
                  (v) => setState(() => selectedTeamLead = v),
            ),
          ),

          SizedBox(
            width: desktop ? 250 : double.infinity,
            child: _dropdown(
              "Trainer",
              trainers,
              selectedTrainer,
                  (v) => setState(() => selectedTrainer = v),
            ),
          ),

          SizedBox(
            width: desktop ? 250 : double.infinity,
            child: _dropdown(
              "College",
              colleges,
              selectedCollege,
                  (v) => setState(() => selectedCollege = v),
            ),
          ),
        ],
      );
    });
  }

  /// UI
  @override
  Widget build(BuildContext context) {

    return WillPopScope(
      onWillPop: _onBackPressed,
      child: Scaffold(
        body: Stack(
          children: [

            _animatedBackground(),

            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [

                          const Text(
                            "Trainer Upload Status",
                            style: TextStyle(
                                fontSize: 30,
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),

                          const SizedBox(height: 25),

                          _glassContainer(child: filterSection()),

                          const SizedBox(height: 20),

                          SizedBox(
                            width: 250,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: loadFilteredData,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: const Text(
                                "View Upload Status",
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),

                          const SizedBox(height: 30),

                          loading
                              ? const CustomLoader(message: "Loading...")
                              : trainerTasks.isEmpty
                              ? const Text(
                            "No data found",
                            style:
                            TextStyle(color: Colors.white70),
                          )
                              : ListView.builder(
                            shrinkWrap: true,
                            physics:
                            const NeverScrollableScrollPhysics(),
                            itemCount: trainerTasks.length,
                            itemBuilder: (_, i) =>
                                trainerCard(trainerTasks[i]),
                          )
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}

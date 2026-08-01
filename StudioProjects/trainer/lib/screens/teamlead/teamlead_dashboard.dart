import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../../services/api_client.dart';
import '../auth/login_page.dart';
import 'trainer_details_page.dart';

class TeamLeadDashboardPage extends StatefulWidget {
  final String teamLeadId;

  const TeamLeadDashboardPage({super.key, required this.teamLeadId});

  @override
  State<TeamLeadDashboardPage> createState() => _TeamLeadDashboardPageState();
}

class _TeamLeadDashboardPageState extends State<TeamLeadDashboardPage>
    with SingleTickerProviderStateMixin {
  final Dio _dio = ApiClient().dio;

  Map<String, dynamic>? mapping;
  List<Map<String, dynamic>> trainers = [];
  List<Map<String, dynamic>> allSessionsList = [];

  bool loading = true;

  late AnimationController fadeController;
  late Animation<double> fadeAnimation;

  @override
  void initState() {
    super.initState();

    fadeController =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    fadeAnimation = CurvedAnimation(parent: fadeController, curve: Curves.easeIn);

    fetchDashboard();
  }

  @override
  void dispose() {
    fadeController.dispose();
    super.dispose();
  }

  Future<void> fetchDashboard() async {
    try {
      // Fetch course-trainer mapping
      final mappingRes = await _dio.get(
        "/course-trainer-mapping/",
        queryParameters: {"team_lead": widget.teamLeadId},
      );

      final mappingData = mappingRes.data["results"] ?? [];

      if (mappingData.isNotEmpty) {
        mapping = mappingData.first;

        // Fetch session submissions
        final sessionRes = await _dio.get(
          "/session-submissions/",
          queryParameters: {"course": mapping!["course"]},
        );

        final data = sessionRes.data["results"] ?? [];

        Map<int, Map<String, dynamic>> unique = {};

        for (var t in data) {
          if (t["trainer"] != null) {
            unique[t["trainer"]] = Map<String, dynamic>.from(t);
          }
        }

        trainers = unique.values.toList();
        allSessionsList = List<Map<String, dynamic>>.from(data);
      }
    } catch (e) {
      debugPrint("Dashboard Error: $e");
    }

    setState(() => loading = false);
    fadeController.forward();
  }

  String greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return "Good Morning ☀";
    if (h < 17) return "Good Afternoon 🌤";
    return "Good Evening 🌙";
  }

  Color statusColor(Map trainer) {
    if (trainer["outtime_photo"] != null) return Colors.green;
    if (trainer["intime_photo"] != null) return Colors.orange;
    return Colors.red;
  }

  String statusText(Map trainer) {
    if (trainer["outtime_photo"] != null) return "Completed";
    if (trainer["intime_photo"] != null) return "In Progress";
    return "Not Uploaded";
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
              (route) => false,
        );
        return false;
      },
      child: Scaffold(
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : Stack(
          children: [
            background(),
            FadeTransition(
              opacity: fadeAnimation,
              child: Column(
                children: [
                  header(),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          courseCard(),
                          const SizedBox(height: 30),
                          trainersSection(),
                        ],
                      ),
                    ),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget background() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFFEFF6FF),
            Color(0xFFF8FAFC),
            Color(0xFFFFFFFF),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }

  Widget header() {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(35),
        bottomRight: Radius.circular(35),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(30, 70, 30, 50),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF6366F1), Color(0xFF3B82F6)],
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(greeting(), style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 6),
                  const Text(
                    "Team Lead Dashboard",
                    style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.logout, color: Colors.white),
                onPressed: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                        (route) => false,
                  );
                },
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget courseCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(),
      child: Row(
        children: [
          const Icon(Icons.school, size: 32, color: Color(0xFF6366F1)),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              mapping?["course_title"] ?? "-",
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          )
        ],
      ),
    );
  }

  Widget trainersSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Trainer Status",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 15),
        if (trainers.isEmpty)
          const Text("No trainers mapped"),
        ...trainers.map((trainer) {
          return InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TrainerDetailsPage(
                    trainer: trainer,
                    allSessions: allSessionsList, // <-- Pass sessions here
                  ),
                ),
              );
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(18),
              decoration: cardDecoration(),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: statusColor(trainer),
                    child: const Icon(Icons.person, color: Colors.white),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      trainer["trainer_username"] ?? "-",
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                    ),
                  ),
                  Text(
                    statusText(trainer),
                    style: TextStyle(
                        color: statusColor(trainer), fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_ios, size: 14)
                ],
              ),
            ),
          );
        }).toList()
      ],
    );
  }

  BoxDecoration cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      boxShadow: [
        BoxShadow(blurRadius: 20, offset: const Offset(0, 8), color: Colors.black.withValues(alpha: 0.05))
      ],
    );
  }
}

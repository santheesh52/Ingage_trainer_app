import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../../app/app_routes.dart';
import '../../services/api_client.dart';

class TrainerDashboard extends StatefulWidget {
  final int trainerId;
  final String trainerName;

  const TrainerDashboard({
    super.key,
    required this.trainerId,
    required this.trainerName,
  });

  @override
  State<TrainerDashboard> createState() => _TrainerDashboardState();
}

class _TrainerDashboardState extends State<TrainerDashboard>
    with SingleTickerProviderStateMixin {
  final Dio _dio = ApiClient().dio;

  List<Map<String, dynamic>> _mappings = [];
  Map<String, dynamic>? _selectedMapping;
  Map<String, dynamic>? _selectedCollege;

  bool _loading = true;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // ================= INIT =================

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut);

    _fetchMappings();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  // ================= FETCH API =================

  Future<void> _fetchMappings() async {
    try {
      final response = await _dio.get('/course-trainer-mapping/');

      final results = (response.data['results'] as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

      if (!mounted) return;

      setState(() {
        _mappings = results;
        _selectedMapping = results.isNotEmpty ? results.first : null;
        _loading = false;
      });

      _fadeController.forward();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });
    }
  }

  // ================= GREETING =================

  String _getGreeting() {
    final hour = DateTime.now().hour;

    if (hour < 12) return "Good Morning ☀";
    if (hour < 17) return "Good Afternoon 🌤";

    return "Good Evening 🌙";
  }

  String _getReminderMessage() {
    final hour = DateTime.now().hour;

    if (hour < 12) {
      return "Don't forget to capture your In-Time Photo.";
    } else if (hour < 17) {
      return "Make sure attendance is uploaded.";
    } else {
      return "Complete your Out-Time Photo before leaving.";
    }
  }

  // ================= NAVIGATION =================

  void _navigateToModule(String key) {
    if (_selectedMapping == null || _selectedCollege == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a college")),
      );
      return;
    }

    final args = {
      'courseId': _toInt(_selectedMapping!['course']),
      'collegeId': _toInt(_selectedCollege!['id']),
      'trainerId': widget.trainerId,
      'inchargeId': _toInt(_selectedMapping!['trainer_incharge']),
      'sessionId': _toInt(_selectedMapping!['id']),
      'interventionId': _toInt(_selectedMapping!['id']),
    };

    switch (key) {
      case 'in_time_photo':
        Navigator.pushNamed(context, AppRoutes.trainerInTime, arguments: args);
        break;

      case 'student_photos':
        Navigator.pushNamed(context, AppRoutes.studentPhotos, arguments: args);
        break;

      case 'intervention_sheet':
        Navigator.pushNamed(context, AppRoutes.interventionUpload,
            arguments: args);
        break;

      case 'attendance_upload':
        Navigator.pushNamed(context, AppRoutes.attendanceUpload,
            arguments: args);
        break;

      case 'out_time_photo':
        Navigator.pushNamed(context, AppRoutes.trainerOutTime, arguments: args);
        break;
    }
  }

  int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    return int.tryParse(value.toString()) ?? 0;
  }

  // ================= UI =================

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isTablet = width >= 768;
    final enabled = _selectedCollege != null;

    return WillPopScope(
      onWillPop: () async {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.login,
              (route) => false,
        );
        return false;
      },
      child: Scaffold(
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : Stack(
          children: [
            _background(),
            FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                children: [
                  _header(),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: isTablet ? 50 : 22,
                        vertical: 30,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _courseDropdown(),
                          const SizedBox(height: 25),
                          if (_selectedMapping != null) _infoCard(),
                          const SizedBox(height: 35),
                          _sectionTitle("Select College"),
                          const SizedBox(height: 15),
                          if (_selectedMapping != null)
                            _collegeSelector(),
                          const SizedBox(height: 40),
                          _sectionTitle("Modules"),
                          const SizedBox(height: 20),
                          _modulesGrid(enabled, isTablet),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= BACKGROUND =================

  Widget _background() {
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

  // ================= HEADER =================

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(30, 70, 20, 50),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF6366F1),
            Color(0xFF3B82F6),
          ],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(35),
          bottomRight: Radius.circular(35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🔥 Top Row (Greeting + Logout)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _getGreeting(),
                style: const TextStyle(color: Colors.white70),
              ),
              IconButton(
                icon: const Icon(Icons.logout, color: Colors.white),
                onPressed: () {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    AppRoutes.login,
                        (route) => false,
                  );
                },
              ),
            ],
          ),

          const SizedBox(height: 6),

          Text(
            widget.trainerName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 18),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Icon(Icons.notifications, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _getReminderMessage(),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  // ================= COURSE DROPDOWN =================

  Widget _courseDropdown() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(),
      child: DropdownButtonFormField<Map<String, dynamic>>(
        value: _selectedMapping,
        decoration:
        const InputDecoration.collapsed(hintText: "Select Course"),
        items: _mappings.map((map) {
          return DropdownMenuItem(
            value: map,
            child: Text(map['course_title'] ?? ''),
          );
        }).toList(),
        onChanged: (val) {
          setState(() {
            _selectedMapping = val;
            _selectedCollege = null;
          });
        },
      ),
    );
  }

  // ================= INFO CARD =================

  Widget _infoCard() {
    final map = _selectedMapping!;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          _infoRow("Course", map['course_title']),
          const SizedBox(height: 12),
          _infoRow("Trainer", map['trainer_name']),
          const SizedBox(height: 12),
          _infoRow("Team Lead", map['trainer_incharge_name']),
        ],
      ),
    );
  }

  Widget _infoRow(String label, dynamic value) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Text(
            label,
            style: const TextStyle(
                fontWeight: FontWeight.w600, color: Colors.grey),
          ),
        ),
        Expanded(
          flex: 5,
          child: Text(value?.toString() ?? "-"),
        ),
      ],
    );
  }

  // ================= COLLEGE SELECTOR =================

  Widget _collegeSelector() {
    final names = _selectedMapping!['college_names'] ?? [];
    final ids = _selectedMapping!['colleges'] ?? [];

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: List.generate(names.length, (i) {
        final selected = _selectedCollege?['college_name'] == names[i];

        return ChoiceChip(
          label: Text(names[i]),
          selected: selected,
          selectedColor: const Color(0xFF6366F1),
          onSelected: (_) {
            setState(() {
              _selectedCollege = {
                'college_name': names[i],
                'id': (i < ids.length) ? ids[i] : 0,
              };
            });
          },
        );
      }),
    );
  }

  // ================= MODULE GRID =================

  Widget _modulesGrid(bool enabled, bool isTablet) {
    final modules = [
      {'title': 'In-Time Photo', 'icon': Icons.camera_alt, 'key': 'in_time_photo'},
      {'title': 'Student Photos', 'icon': Icons.people, 'key': 'student_photos'},
      {'title': 'Intervention Sheet', 'icon': Icons.assignment, 'key': 'intervention_sheet'},
      {'title': 'Attendance Upload', 'icon': Icons.fact_check, 'key': 'attendance_upload'},
      {'title': 'Out-Time Photo', 'icon': Icons.logout, 'key': 'out_time_photo'},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: modules.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isTablet ? 3 : 2,
        crossAxisSpacing: 18,
        mainAxisSpacing: 18,
        mainAxisExtent: 150,
      ),
      itemBuilder: (_, i) {
        final m = modules[i];

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: enabled
                ? const LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF3B82F6)])
                : null,
            color: enabled ? null : Colors.grey.shade300,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: enabled ? () => _navigateToModule(m['key'] as String) : null,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(m['icon'] as IconData, color: Colors.white, size: 30),
                const SizedBox(height: 14),
                Text(
                  m['title'].toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ================= CARD STYLE =================

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          blurRadius: 25,
          offset: const Offset(0, 10),
          color: Colors.black.withOpacity(0.05),
        )
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
    );
  }
}
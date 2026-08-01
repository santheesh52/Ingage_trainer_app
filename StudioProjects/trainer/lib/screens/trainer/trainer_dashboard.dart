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

  Future<void> _navigateToModule(String key) async {
    if (_selectedMapping == null || _selectedCollege == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a college first.'),
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.all(16),
        ),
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

    String route;
    switch (key) {
      case 'in_time_photo':
        route = AppRoutes.trainerInTime;
        break;
      case 'student_photos':
        route = AppRoutes.studentPhotos;
        break;
      case 'intervention_sheet':
        route = AppRoutes.interventionUpload;
        break;
      case 'attendance_upload':
        route = AppRoutes.attendanceUpload;
        break;
      case 'out_time_photo':
        route = AppRoutes.trainerOutTime;
        break;
      default:
        route = AppRoutes.trainerDashboard;
    }

    final result = await Navigator.pushNamed(context, route, arguments: args);

    if (!mounted || result != true) return;

    final message = switch (key) {
      'in_time_photo' => 'In-Time Photo completed successfully.',
      'attendance_upload' => 'Attendance uploaded successfully.',
      'out_time_photo' => 'Out-Time Photo completed successfully.',
      'student_photos' => 'Student photos uploaded successfully.',
      'intervention_sheet' => 'Intervention sheet submitted successfully.',
      _ => 'Task completed successfully.',
    };

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF16A34A),
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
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
    final contentPadding = EdgeInsets.symmetric(
      horizontal: isTablet ? 28 : 20,
      vertical: 20,
    );

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.login,
          (route) => false,
        );
      },
      child: Scaffold(
        body: SafeArea(
          child: _loading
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
                              padding: contentPadding,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _courseDropdown(),
                                  const SizedBox(height: 20),
                                  if (_selectedMapping != null) _infoCard(),
                                  const SizedBox(height: 24),
                                  _sectionTitle('Select College'),
                                  const SizedBox(height: 12),
                                  if (_selectedMapping != null)
                                    _collegeSelector(),
                                  const SizedBox(height: 24),
                                  _sectionTitle('Modules'),
                                  const SizedBox(height: 12),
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
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF2563EB),
            Color(0xFF3B82F6),
          ],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _getGreeting(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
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
          const SizedBox(height: 8),
          Text(
            widget.trainerName,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Icon(Icons.notifications_active_rounded,
                    color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _getReminderMessage(),
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================= COURSE DROPDOWN =================

  Widget _courseDropdown() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: _cardDecoration(),
      child: DropdownButtonFormField<Map<String, dynamic>>(
        value: _selectedMapping,
        decoration: InputDecoration(
          labelText: 'Select Course',
          prefixIcon: const Icon(Icons.school_outlined),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
        ),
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
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Session Details',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _infoRow('Course', map['course_title']),
          const SizedBox(height: 12),
          _infoRow('Trainer', map['trainer_name']),
          const SizedBox(height: 12),
          _infoRow('Team Lead', map['trainer_incharge_name']),
        ],
      ),
    );
  }

  Widget _infoRow(String label, dynamic value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),
        ),
        Expanded(
          child: Text(value?.toString() ?? '-',
              style: const TextStyle(fontWeight: FontWeight.w500)),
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
          label: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(names[i]),
          ),
          selected: selected,
          selectedColor: const Color(0xFF2563EB),
          backgroundColor: Colors.white,
          side: BorderSide(color: Colors.grey.shade300),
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
      {
        'title': 'In-Time Photo',
        'icon': Icons.camera_alt_rounded,
        'key': 'in_time_photo'
      },
      {
        'title': 'Student Photos',
        'icon': Icons.people_alt_rounded,
        'key': 'student_photos'
      },
      {
        'title': 'Intervention Sheet',
        'icon': Icons.assignment_rounded,
        'key': 'intervention_sheet'
      },
      {
        'title': 'Attendance Upload',
        'icon': Icons.fact_check_rounded,
        'key': 'attendance_upload'
      },
      {
        'title': 'Out-Time Photo',
        'icon': Icons.logout_rounded,
        'key': 'out_time_photo'
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: modules.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isTablet ? 3 : 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        mainAxisExtent: 150,
      ),
      itemBuilder: (_, i) {
        final m = modules[i];
        final isEnabled = enabled;

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: isEnabled
                ? const LinearGradient(
                    colors: [Color(0xFF2563EB), Color(0xFF60A5FA)],
                  )
                : null,
            color: isEnabled ? null : Colors.grey.shade200,
            boxShadow: [
              if (isEnabled)
                BoxShadow(
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                  color: Colors.blue.withValues(alpha: 0.16),
                ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: isEnabled
                  ? () {
                      _navigateToModule(m['key'] as String);
                    }
                  : null,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(m['icon'] as IconData,
                        color: isEnabled ? Colors.white : Colors.grey.shade700,
                        size: 28),
                    const SizedBox(height: 12),
                    Text(
                      m['title'].toString(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isEnabled ? Colors.white : Colors.grey.shade800,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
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
      border: Border.all(color: Colors.grey.shade100),
      boxShadow: [
        BoxShadow(
          blurRadius: 20,
          offset: const Offset(0, 10),
          color: Colors.black.withValues(alpha: 0.05),
        ),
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

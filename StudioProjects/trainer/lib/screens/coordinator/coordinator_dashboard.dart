import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../auth/login_page.dart';
import 'mapping/mapping_selection_page.dart';
import 'view_mappings_page.dart';
import 'view_uploaded_files_page.dart';
import 'add/course_list_page.dart';
import 'add/college_list_page.dart';
import 'add/trainer_list_page.dart';
import 'trainer_upload_status_page.dart';
import '../../../services/api_client.dart';

class CoordinatorDashboardPage extends StatefulWidget {
  final String coordinatorName;
  final String coordinatorId;

  const CoordinatorDashboardPage({
    super.key,
    this.coordinatorName = "Coordinator",
    this.coordinatorId = "CO1",
  });

  @override
  State<CoordinatorDashboardPage> createState() =>
      _CoordinatorDashboardPageState();
}

class _CoordinatorDashboardPageState extends State<CoordinatorDashboardPage>
    with TickerProviderStateMixin {
  static const Color brandColor = Color(0xFF00A67C);

  bool isSidebarCollapsed = false;
  int selectedIndex = 0;

  int totalTrainers = 0;
  int totalColleges = 0;
  int polytechnicColleges = 0;
  int engineeringColleges = 0;
  int dailySent = 60;
  int dailyNotSent = 30;

  late AnimationController _counterController;
  late Animation<double> _totalTrainersAnim;
  late Animation<double> _totalCollegesAnim;
  late Animation<double> _polytechnicAnim;
  late Animation<double> _engineeringAnim;
  late Animation<double> _dailySentAnim;
  late Animation<double> _dailyNotSentAnim;

  final Dio dio = ApiClient().dio;

  final List<_MenuItem> menuItems = [
    _MenuItem("Dashboard", Icons.dashboard),
    _MenuItem("Trainer List", Icons.people_alt_rounded),
    _MenuItem("Course List", Icons.menu_book_rounded),
    _MenuItem("College List", Icons.school_rounded),
    _MenuItem("Map Trainers", Icons.link),
    _MenuItem("View Mappings", Icons.visibility),
    _MenuItem("Uploaded Files", Icons.upload_file),
    _MenuItem("Upload Status", Icons.fact_check),
    _MenuItem("Logout", Icons.logout),
  ];

  @override
  void initState() {
    super.initState();
    _counterController =
        AnimationController(vsync: this, duration: const Duration(seconds: 2));
    _initAnimations();
    _fetchTotals();
  }

  void _initAnimations() {
    _totalTrainersAnim =
        Tween<double>(begin: 0, end: totalTrainers.toDouble())
            .animate(_counterController);
    _totalCollegesAnim =
        Tween<double>(begin: 0, end: totalColleges.toDouble())
            .animate(_counterController);
    _polytechnicAnim =
        Tween<double>(begin: 0, end: polytechnicColleges.toDouble())
            .animate(_counterController);
    _engineeringAnim =
        Tween<double>(begin: 0, end: engineeringColleges.toDouble())
            .animate(_counterController);
    _dailySentAnim =
        Tween<double>(begin: 0, end: dailySent.toDouble())
            .animate(_counterController);
    _dailyNotSentAnim =
        Tween<double>(begin: 0, end: dailyNotSent.toDouble())
            .animate(_counterController);
  }

  Future<void> _fetchTotals() async {
    try {
      final trainerResponse = await dio.get("/users/", queryParameters: {
        "page": 1,
        "limit": 1,
      });

      final collegeResponse = await dio.get("/colleges/", queryParameters: {
        "page": 1,
        "limit": 1000,
      });

      if (!mounted) return;

      final List colleges = collegeResponse.data['results'] ?? [];

      setState(() {
        totalTrainers = trainerResponse.data['count'] ?? 0;
        totalColleges = collegeResponse.data['count'] ?? 0;
        polytechnicColleges =
            colleges.where((c) => c['type'] == 'polytechnic').length;
        engineeringColleges =
            colleges.where((c) => c['type'] == 'engineering').length;

        _initAnimations();
        _counterController.forward(from: 0);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to fetch totals: $e")),
        );
      }
    }
  }

  @override
  void dispose() {
    _counterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width > 800;

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E2C),
      drawer: !isDesktop ? Drawer(child: _buildSidebar()) : null,
      body: isDesktop
          ? Row(
        children: [
          _buildSidebar(),
          Expanded(child: _mainContent(width)),
        ],
      )
          : _mainContent(width),
    );
  }

  Widget _mainContent(double width) {
    return Column(
      children: [
        _buildTopBar(width),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _getSelectedPage(),
          ),
        ),
      ],
    );
  }

  Widget _buildSidebar() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: isSidebarCollapsed ? 70 : 250,
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A3F),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(2, 0))
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 70,
            color: brandColor,
            child: Row(
              children: [
                if (!isSidebarCollapsed)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: Text(
                        "Admin Pro",
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                IconButton(
                  icon: const Icon(Icons.menu, color: Colors.white),
                  onPressed: () {
                    setState(() {
                      isSidebarCollapsed = !isSidebarCollapsed;
                    });
                  },
                )
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: menuItems.length,
              itemBuilder: (context, index) {
                final isSelected = selectedIndex == index;
                return MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    decoration: isSelected
                        ? BoxDecoration(
                      color: brandColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    )
                        : null,
                    child: ListTile(
                      leading: Icon(menuItems[index].icon,
                          color: isSelected ? brandColor : Colors.grey[400]),
                      title: isSidebarCollapsed
                          ? null
                          : Text(
                        menuItems[index].title,
                        style: TextStyle(
                            color: isSelected
                                ? brandColor
                                : Colors.grey[200],
                            fontWeight: FontWeight.w600),
                      ),
                      onTap: () => _handleNavigation(index),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(double width) {
    return Container(
      height: 120,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A3F),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          if (width <= 800)
            Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu, color: Colors.white),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              "Admin Pro Dashboard",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 22,
                color: Colors.white,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          CircleAvatar(
            backgroundColor: brandColor,
            child: Text(
              widget.coordinatorName[0],
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _getSelectedPage() {
    switch (selectedIndex) {
      case 0:
        return _dashboardHome();
      case 1:
        return const TrainerListPage();
      case 2:
        return const CourseListPage();
      case 3:
        return const CollegeListPage();
      case 4:
        return const MappingSelectionPage();
      case 5:
        return const ViewMappingsPage();
      case 6:
        return const ViewUploadedFilesPage();
      case 7:
        return TrainerUploadStatusPage();
      case 8:
      // Logout
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const LoginPage()),
                  (route) => false);
        });
        return const SizedBox();
      default:
        return _dashboardHome();
    }
  }

  Widget _dashboardHome() {
    final stats = [
      {
        "title": "Total Trainers",
        "value": _totalTrainersAnim,
        "icon": Icons.people,
        "color": Colors.green
      },
      {
        "title": "Total Colleges",
        "value": _totalCollegesAnim,
        "icon": Icons.school,
        "color": Colors.blue
      },
      {
        "title": "Polytechnic Colleges",
        "value": _polytechnicAnim,
        "icon": Icons.school_outlined,
        "color": Colors.orange
      },
      {
        "title": "Engineering Colleges",
        "value": _engineeringAnim,
        "icon": Icons.engineering,
        "color": Colors.purple
      },
      {
        "title": "Daily Sent",
        "value": _dailySentAnim,
        "icon": Icons.send,
        "color": Colors.teal
      },
      {
        "title": "Daily Not Sent",
        "value": _dailyNotSentAnim,
        "icon": Icons.warning,
        "color": Colors.red
      },
    ];

    return LayoutBuilder(builder: (context, constraints) {
      final isMobile = constraints.maxWidth < 800;
      return SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Wrap(
          spacing: 20,
          runSpacing: 20,
          children: stats.map((s) {
            return SizedBox(
                width: isMobile ? constraints.maxWidth : 180,
                child: _ProStatCard(
                    s["title"] as String,
                    s["value"] as Animation<double>,
                    s["icon"] as IconData,
                    s["color"] as Color));
          }).toList(),
        ),
      );
    });
  }

  void _handleNavigation(int index) {
    setState(() => selectedIndex = index);
    if (MediaQuery.of(context).size.width <= 800) {
      Navigator.pop(context);
    }
  }
}

class _ProStatCard extends StatelessWidget {
  final String title;
  final Animation<double> animation;
  final IconData icon;
  final Color color;

  const _ProStatCard(this.title, this.animation, this.icon, this.color,
      {super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 5)),
            ],
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 36),
              const SizedBox(height: 8),
              Text(title,
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text(animation.value.toInt().toString(),
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold)),
            ],
          ),
        );
      },
    );
  }
}

class _MenuItem {
  final String title;
  final IconData icon;
  _MenuItem(this.title, this.icon);
}

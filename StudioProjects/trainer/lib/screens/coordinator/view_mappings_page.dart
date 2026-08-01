import 'dart:ui';
import 'package:flutter/material.dart';
import '../../models/mapping_model.dart';
import '../../services/api_client.dart';

class ViewMappingsPage extends StatefulWidget {
  const ViewMappingsPage({super.key});

  @override
  State<ViewMappingsPage> createState() => _ViewMappingsPageState();
}

class _ViewMappingsPageState extends State<ViewMappingsPage>
    with SingleTickerProviderStateMixin {
  // ---------------- Constants ----------------
  static const Color primaryColor = Color(0xFF00C896);
  final ApiClient api = ApiClient();

  // ---------------- Data ----------------
  final Map<int, String> courseMap = {};
  final Map<int, String> userMap = {};
  final Map<int, String> collegeMap = {};

  List<MappingModel> allMappings = [];
  List<MappingModel> filteredMappings = [];

  int? selectedCourseId;
  int? selectedTrainerId;
  int? selectedCollegeId;

  bool loading = true;

  // ---------------- Background Animation ----------------
  late final AnimationController _bgController;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
    _loadData();
  }

  @override
  void dispose() {
    _bgController.dispose();
    super.dispose();
  }

  // ---------------- Load Data ----------------
  Future<void> _loadData() async {
    try {
      final mappingResp = await api.get(
        '/course-trainer-mapping/',
        queryParameters: {'page_size': 1000},
      );

      final List mappingList =
      mappingResp is List ? mappingResp : (mappingResp['results'] ?? []);

      final responses = await Future.wait([
        api.get('/courses/', queryParameters: {'page_size': 1000}),
        api.get('/users/', queryParameters: {'page_size': 1000}),
        api.get('/colleges/', queryParameters: {'page_size': 1000}),
      ]);

      for (final c in responses[0]['results'] ?? []) {
        courseMap[c['id']] = c['title'] ?? 'Untitled Course';
      }
      for (final u in responses[1]['results'] ?? []) {
        userMap[u['id']] = u['username'] ?? 'Unknown';
      }
      for (final c in responses[2]['results'] ?? []) {
        collegeMap[c['id']] = c['name'] ?? 'Unnamed College';
      }

      allMappings = mappingList.map((e) => MappingModel.fromJson(e)).toList();
      filteredMappings = List.from(allMappings);
    } catch (e) {
      debugPrint('Error loading mappings: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  // ---------------- Apply Filters ----------------
  void _applyFilters() {
    filteredMappings = allMappings.where((m) {
      final courseMatch =
          selectedCourseId == null || m.courseId == selectedCourseId;
      final trainerMatch =
          selectedTrainerId == null || m.trainerId == selectedTrainerId;
      final collegeMatch = selectedCollegeId == null ||
          m.collegeIds.contains(selectedCollegeId);
      return courseMatch && trainerMatch && collegeMatch;
    }).toList();
    setState(() {});
  }

  // ---------------- Filter Bottom Sheet ----------------
  void _openFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        builder: (_, controller) {
          return Container(
            decoration: const BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            padding: const EdgeInsets.all(16),
            child: ListView(
              controller: controller,
              children: [
                const Center(
                  child: SizedBox(
                    width: 40,
                    child: Divider(color: Colors.white70, thickness: 3),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Filter Mappings',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                _filterDropdown(
                    'Course', courseMap, selectedCourseId, (v) => selectedCourseId = v),
                const SizedBox(height: 12),
                _filterDropdown(
                    'Trainer', userMap, selectedTrainerId, (v) => selectedTrainerId = v),
                const SizedBox(height: 12),
                _filterDropdown(
                    'College', collegeMap, selectedCollegeId, (v) => selectedCollegeId = v),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white70),
                        ),
                        onPressed: () {
                          selectedCourseId = null;
                          selectedTrainerId = null;
                          selectedCollegeId = null;
                          _applyFilters();
                          Navigator.pop(context);
                        },
                        child: const Text('Clear'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                        ),
                        onPressed: () {
                          _applyFilters();
                          Navigator.pop(context);
                        },
                        child: const Text('Apply'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _filterDropdown<T>(
      String label, Map<T, String> items, T? value, ValueChanged<T?> onChanged) {
    return DropdownButtonFormField<T>(
      isExpanded: true,
      value: value,
      dropdownColor: Colors.grey[900],
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Colors.black54,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      items: items.entries
          .map((e) => DropdownMenuItem<T>(
        value: e.key,
        child: Text(
          e.value,
          style: const TextStyle(color: Colors.white),
        ),
      ))
          .toList(),
      onChanged: onChanged,
    );
  }

  // ---------------- Animated Background ----------------
  Widget _animatedBackground() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (_, __) => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(-1 + _bgController.value * 2, -1),
            end: Alignment(1 - _bgController.value * 2, 1),
            colors: const [
              Color(0xFF0F2027),
              Color(0xFF203A43),
              Color(0xFF2C5364),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- Glass Card ----------------
  Widget _glassMappingCard(MappingModel map) {
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0.95, end: 1),
      duration: const Duration(milliseconds: 300),
      builder: (context, double scale, child) {
        return Transform.scale(scale: scale, child: child);
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.05),
                  Colors.white.withValues(alpha: 0.1)
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Mapping #${map.id}',
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                const SizedBox(height: 8),
                _detailRow('Course', courseMap[map.courseId] ?? '-'),
                _detailRow('Team Lead', userMap[map.teamleadId] ?? '-'),
                _detailRow('Trainer', userMap[map.trainerId] ?? '-'),
                const SizedBox(height: 6),
                _collegeChips(map.collegeIds),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 14, color: Colors.white70),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }

  Widget _collegeChips(List<int> ids) {
    if (ids.isEmpty) return const Text('Colleges: -', style: TextStyle(color: Colors.white70));
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: ids.map((id) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [primaryColor.withValues(alpha: 0.7), primaryColor],
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            collegeMap[id] ?? '-',
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width >= 1100
        ? 4
        : width >= 800
        ? 3
        : width >= 500
        ? 2
        : 1;

    return Scaffold(
      body: Stack(
        children: [
          _animatedBackground(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Mappings',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.filter_list),
                        label: const Text('Filter'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                        ),
                        onPressed: _openFilterSheet,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: loading
                        ? const Center(
                      child: CircularProgressIndicator(color: primaryColor),
                    )
                        : filteredMappings.isEmpty
                        ? const Center(
                      child: Text(
                        'No mappings found.',
                        style: TextStyle(color: Colors.white70, fontSize: 16),
                      ),
                    )
                        : GridView.builder(
                      itemCount: filteredMappings.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        childAspectRatio: 1.2,
                      ),
                      itemBuilder: (_, index) =>
                          _glassMappingCard(filteredMappings[index]),
                    ),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

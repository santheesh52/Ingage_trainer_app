import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../services/api_client.dart';

/// ------------------- Models -------------------
class College {
  final int id;
  final String name;
  College({required this.id, required this.name});
  factory College.fromJson(Map<String, dynamic> json) =>
      College(id: json['id'], name: json['name'] ?? 'Unnamed College');
}

class Course {
  final int id;
  final String name;
  Course({required this.id, required this.name});
  factory Course.fromJson(Map<String, dynamic> json) => Course(
      id: json['id'], name: json['title'] ?? json['name'] ?? 'Untitled Course');
}

class User {
  final int id;
  final String name;
  final String role;
  User({required this.id, required this.name, required this.role});
  factory User.fromJson(Map<String, dynamic> json) => User(
      id: json['id'], name: json['username'] ?? json['name'] ?? 'User', role: json['role'] ?? '');
}

/// ------------------- Page -------------------
class MappingSelectionPage extends StatefulWidget {
  final void Function(int course, int teamLead, int trainer, List<int> colleges)? onSelected;
  const MappingSelectionPage({super.key, this.onSelected});

  @override
  State<MappingSelectionPage> createState() => _MappingSelectionPageState();
}

class _MappingSelectionPageState extends State<MappingSelectionPage>
    with SingleTickerProviderStateMixin {
  final ApiClient api = ApiClient();
  AnimationController? _bgController;

  List<Course> courses = [];
  List<User> teamLeads = [];
  List<User> trainers = [];
  List<College> _courseColleges = [];

  int? selectedCourse;
  int? selectedTeamLead;
  int? selectedTrainer;
  List<int> selectedColleges = [];

  bool isLoading = false;
  bool isSubmitting = false;

  static const Color primaryColor = Color(0xFF00C896);

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(vsync: this, duration: const Duration(seconds: 8))
      ..repeat(reverse: true);
    _fetchData();
  }

  @override
  void dispose() {
    _bgController?.dispose();
    super.dispose();
  }

  /// ------------------- API -------------------
  Future<void> _fetchData() async {
    setState(() => isLoading = true);
    try {
      final courseResp = await api.get('/courses/', queryParameters: {'page_size': 1000});
      courses = ((courseResp['results'] as List?) ?? []).map((e) => Course.fromJson(e)).toList();

      final userResp = await api.get('/users/', queryParameters: {'page_size': 1000});
      final users = ((userResp['results'] as List?) ?? []).map((e) => User.fromJson(e)).toList();

      teamLeads = users.where((u) => u.role == 'TEAM_LEAD').toList();
      trainers = users.where((u) => u.role == 'TRAINER').toList();
    } catch (e) {
      _showError('Failed to load data');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _saveMapping() async {
    if (!canSubmit) return;
    final payload = {
      "course": selectedCourse,
      "trainer_incharge": selectedTeamLead,
      "trainer": selectedTrainer,
      "colleges": selectedColleges,
    };
    try {
      setState(() => isSubmitting = true);
      await api.post('/course-trainer-mapping/', body: payload);
      _showSuccess('Mapping saved successfully');
      widget.onSelected?.call(selectedCourse!, selectedTeamLead!, selectedTrainer!, selectedColleges);
    } catch (e) {
      _showError('Failed to save mapping');
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  bool get canSubmit =>
      selectedCourse != null && selectedTeamLead != null && selectedTrainer != null && selectedColleges.isNotEmpty;

  /// ------------------- UI -------------------
  Widget _animatedBackground() {
    return AnimatedBuilder(
      animation: _bgController!,
      builder: (_, __) => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(-1 + _bgController!.value * 2, -1),
            end: Alignment(1 - _bgController!.value * 2, 1),
            colors: const [Color(0xFF0F2027), Color(0xFF203A43), Color(0xFF2C5364)],
          ),
        ),
      ),
    );
  }

  Widget _glassContainer({required Widget child}) => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: Colors.white.withValues(alpha: 0.08),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: child,
      ),
    ),
  );

  Widget _dropdown<T>({
    required String label,
    required int? value,
    required List<T> items,
    required String Function(T) text,
    required int Function(T) id,
    required ValueChanged<int?> onChanged,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: DropdownButtonFormField<int>(
          value: value,
          dropdownColor: Colors.black.withValues(alpha: 0.8),
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
            filled: true,
            fillColor: Colors.black.withValues(alpha: 0.2),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              borderRadius: BorderRadius.circular(16),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: primaryColor),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          items: items
              .map((e) => DropdownMenuItem<int>(
            value: id(e),
            child: Text(text(e)),
          ))
              .toList(),
          onChanged: onChanged,
        ),
      );

  Widget _collegeChips() {
    if (selectedCourse == null) return const Text('Select a course to see colleges', style: TextStyle(color: Colors.white70));
    if (_courseColleges.isEmpty) return const Text('No colleges for this course', style: TextStyle(color: Colors.white70));

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _courseColleges.map((c) {
        final selected = selectedColleges.contains(c.id);
        return FilterChip(
          label: Text(c.name, style: TextStyle(color: selected ? Colors.white : Colors.white70, fontWeight: FontWeight.w600)),
          selected: selected,
          selectedColor: primaryColor,
          backgroundColor: primaryColor.withValues(alpha: 0.3),
          onSelected: (v) {
            setState(() {
              v ? selectedColleges.add(c.id) : selectedColleges.remove(c.id);
            });
          },
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: selected ? 4 : 0,
          shadowColor: Colors.black45,
        );
      }).toList(),
    );
  }

  Widget _header() => const Align(
    alignment: Alignment.centerLeft,
    child: Text(
      "Mapping Selection",
      style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
    ),
  );

  void _showError(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));

  void _showSuccess(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.green));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          _animatedBackground(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  _header(),
                  const SizedBox(height: 25),
                  Expanded(
                    child: isLoading
                        ? const Center(child: CircularProgressIndicator(color: Colors.white))
                        : SingleChildScrollView(
                      child: _glassContainer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _dropdown<Course>(
                              label: 'Course',
                              value: selectedCourse,
                              items: courses,
                              id: (c) => c.id,
                              text: (c) => c.name,
                              onChanged: (v) async {
                                setState(() {
                                  selectedCourse = v;
                                  selectedColleges.clear();
                                  _courseColleges.clear();
                                });
                                try {
                                  final resp = await api.get('/courses/$v/');
                                  final collegeList =
                                      (resp['college_details'] as List?)?.map((e) => College.fromJson(e)).toList() ?? [];
                                  setState(() => _courseColleges = collegeList);
                                } catch (_) {
                                  _showError('Failed to load colleges');
                                }
                              },
                            ),
                            _dropdown<User>(
                              label: 'Team Lead',
                              value: selectedTeamLead,
                              items: teamLeads,
                              id: (u) => u.id,
                              text: (u) => u.name,
                              onChanged: (v) => setState(() => selectedTeamLead = v),
                            ),
                            _dropdown<User>(
                              label: 'Trainer',
                              value: selectedTrainer,
                              items: trainers,
                              id: (u) => u.id,
                              text: (u) => u.name,
                              onChanged: (v) => setState(() => selectedTrainer = v),
                            ),
                            const SizedBox(height: 16),
                            const Text("Colleges", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            _collegeChips(),
                            const SizedBox(height: 24),
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: canSubmit && !isSubmitting ? _saveMapping : null,
                                style: ElevatedButton.styleFrom(
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  backgroundColor: primaryColor,
                                  elevation: 6,
                                  shadowColor: Colors.black45,
                                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                child: isSubmitting
                                    ? const CircularProgressIndicator(color: Colors.white)
                                    : const Text("Save Mapping"),
                              ),
                            )
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

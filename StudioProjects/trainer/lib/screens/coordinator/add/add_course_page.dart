import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../services/api_client.dart';

class AddCoursePage extends StatefulWidget {
  const AddCoursePage({super.key});

  @override
  State<AddCoursePage> createState() => _AddCoursePageState();
}

class _AddCoursePageState extends State<AddCoursePage> {
  // ================= DATA =================
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> allColleges = [];
  List<Map<String, dynamic>> colleges = [];

  // ================= SELECTIONS =================
  int? selectedCategoryId;
  final List<int> selectedCollegeIds = [];

  // ================= CONTROLLER =================
  final TextEditingController _courseTitleController = TextEditingController();

  // ================= STATE =================
  bool _isLoading = true;
  bool _isSaving = false;
  bool _animate = false;

  @override
  void initState() {
    super.initState();
    _fetchInitialData();

    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) setState(() => _animate = true);
    });
  }

  Future<void> _fetchInitialData() async {
    try {
      final catRes = await ApiClient().get('/categories/');
      final colRes = await ApiClient().get(
        '/colleges/',
        queryParameters: {'page_size': 1000},
      );

      if (!mounted) return;

      setState(() {
        categories = List<Map<String, dynamic>>.from(catRes['results'] ?? []);
        allColleges = List<Map<String, dynamic>>.from(colRes['results'] ?? []);
        colleges = [];
        _isLoading = false;
      });
    } catch (e) {
      _showCoolAlert("Failed to load data");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _addCourse() async {
    if (_courseTitleController.text.trim().isEmpty) {
      _showCoolAlert("Please enter course title");
      return;
    }
    if (selectedCategoryId == null) {
      _showCoolAlert("Please select category");
      return;
    }
    if (selectedCollegeIds.isEmpty) {
      _showCoolAlert("Please select at least one college");
      return;
    }

    setState(() => _isSaving = true);

    final payload = {
      "title": _courseTitleController.text.trim(),
      "category": selectedCategoryId,
      "colleges": selectedCollegeIds,
    };

    try {
      await ApiClient().post('/courses/', body: payload);
      if (!mounted) return;

      _showCoolAlert("Course added successfully");
      _courseTitleController.clear();
      setState(() {
        selectedCategoryId = null;
        selectedCollegeIds.clear();
        colleges.clear();
      });
    } catch (e) {
      _showCoolAlert("Error adding course");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // ================= COOL GLASS ALERT =================
  void _showCoolAlert(String message) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            gradient: const LinearGradient(
              colors: [Color(0xFF141E30), Color(0xFF243B55)],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.warning_amber_rounded,
                  size: 50, color: Colors.orangeAccent),
              const SizedBox(height: 15),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.tealAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  "OK",
                  style: TextStyle(color: Colors.black),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String label,
    required String? Function(String?)? validator,
    IconData? icon,
    bool obscure = false,
    Widget? suffix,
    TextInputType type = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      validator: validator,
      keyboardType: type,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        prefixIcon: icon != null ? Icon(icon, color: Colors.white70) : null,
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.white.withOpacity(0.08),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Stack(
        children: [
          // 🌈 Gradient background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF141E30), Color(0xFF243B55)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          // 🌫️ Blur effect
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
            child: Container(color: Colors.black.withOpacity(0.2)),
          ),
          // 🔙 Back button
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Align(
                alignment: Alignment.topLeft,
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(30),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.15),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.3),
                      ),
                    ),
                    child: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
          // 💠 Form content
          SafeArea(
            child: Center(
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 700),
                opacity: _animate ? 1 : 0,
                child: AnimatedSlide(
                  duration: const Duration(milliseconds: 700),
                  offset: _animate ? Offset.zero : const Offset(0, 0.15),
                  curve: Curves.easeOut,
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Container(
                      width: width > 600 ? 500 : double.infinity,
                      padding: const EdgeInsets.all(25),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        color: Colors.white.withOpacity(0.08),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.2),
                        ),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            "Add Course",
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 25),
                          _categoryDropdown(),
                          const SizedBox(height: 20),
                          _collegeSelector(),
                          const SizedBox(height: 20),
                          _inputField(
                            controller: _courseTitleController,
                            label: "Course Title",
                            icon: Icons.book,
                            validator: (v) => v == null || v.isEmpty
                                ? "Enter course title"
                                : null,
                          ),
                          const SizedBox(height: 30),
                          SizedBox(
                            width: double.infinity,
                            height: 55,
                            child: ElevatedButton(
                              onPressed: _isSaving ? null : _addCourse,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.tealAccent[400],
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              child: _isSaving
                                  ? const CircularProgressIndicator(
                                  color: Colors.black)
                                  : const Text(
                                "Save Course",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= CATEGORY DROPDOWN =================
  Widget _categoryDropdown() {
    return DropdownButtonFormField<int>(
      value: selectedCategoryId,
      dropdownColor: const Color(0xFF243B55),
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: "Select Category",
        labelStyle: const TextStyle(color: Colors.white70),
        prefixIcon: const Icon(Icons.category, color: Colors.white70),
        filled: true,
        fillColor: Colors.white.withOpacity(0.08),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
      items: categories.map((cat) {
        return DropdownMenuItem<int>(
          value: cat['id'],
          child: Text(cat['name']),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          selectedCategoryId = value;
          selectedCollegeIds.clear();
          colleges = allColleges.where((c) {
            if (c['category'] == null) return false;
            return c['category']['id'] == selectedCategoryId;
          }).toList();
        });
      },
    );
  }

  // ================= COLLEGE SELECTOR =================
  Widget _collegeSelector() {
    if (selectedCategoryId == null) {
      return const Text(
        "Please select category to view colleges",
        style: TextStyle(color: Colors.grey),
      );
    }
    if (colleges.isEmpty) {
      return const Text(
        "No colleges found for this category",
        style: TextStyle(color: Colors.red),
      );
    }
    return InputDecorator(
      decoration: InputDecoration(
        labelText: "Select Colleges",
        labelStyle: const TextStyle(color: Colors.white70),
        prefixIcon: const Icon(Icons.school, color: Colors.white70),
        filled: true,
        fillColor: Colors.white.withOpacity(0.08),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
      child: SizedBox(
        height: 200,
        child: ListView(
          children: colleges.map((clg) {
            final int id = clg['id'];
            final bool selected = selectedCollegeIds.contains(id);
            return CheckboxListTile(
              value: selected,
              title: Text(clg['name'], style: const TextStyle(color: Colors.white)),
              activeColor: Colors.tealAccent,
              checkColor: Colors.black,
              onChanged: (val) {
                setState(() {
                  val == true
                      ? selectedCollegeIds.add(id)
                      : selectedCollegeIds.remove(id);
                });
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _courseTitleController.dispose();
    super.dispose();
  }
}
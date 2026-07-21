import 'dart:ui';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../services/api_client.dart';

class AddCollegePage extends StatefulWidget {
  const AddCollegePage({super.key});

  @override
  State<AddCollegePage> createState() => _AddCollegePageState();
}

class _AddCollegePageState extends State<AddCollegePage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _collegeController = TextEditingController();

  List<Map<String, dynamic>> categories = [];
  int? selectedCategoryId;

  bool _loadingCategories = true;
  bool _saving = false;
  bool _animate = false;

  final Dio api = ApiClient().dio;

  @override
  void initState() {
    super.initState();
    _fetchCategories();

    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) setState(() => _animate = true);
    });
  }

  @override
  void dispose() {
    _collegeController.dispose();
    super.dispose();
  }

  Future<void> _fetchCategories() async {
    try {
      final res = await ApiClient().get('/categories/');
      if (!mounted) return;

      setState(() {
        categories = List<Map<String, dynamic>>.from(res['results'] ?? []);
        _loadingCategories = false;
      });
    } catch (e) {
      if (mounted) setState(() => _loadingCategories = false);
      _showCoolAlert("Failed to load categories");
    }
  }

  Future<void> _saveCollege() async {
    if (_collegeController.text.trim().isEmpty) {
      _showCoolAlert("Please enter college name");
      return;
    }
    if (selectedCategoryId == null) {
      _showCoolAlert("Please select a category");
      return;
    }

    setState(() => _saving = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("accessToken");

      final response = await api.post(
        "/colleges/",
        data: {
          "name": _collegeController.text.trim(),
          "category_id": selectedCategoryId,
        },
        options: Options(
          headers: {
            "Content-Type": "application/json",
            if (token != null) "Authorization": "Bearer $token",
          },
        ),
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        _showCoolAlert("College added successfully");
        _collegeController.clear();
        setState(() => selectedCategoryId = null);
      } else {
        _showCoolAlert("Failed to add college");
      }
    } catch (e) {
      if (!mounted) return;
      _showCoolAlert("Error adding college");
    } finally {
      if (mounted) setState(() => _saving = false);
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
    required String? Function(String?) validator,
    IconData? icon,
    TextInputType type = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: type,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        prefixIcon: icon != null ? Icon(icon, color: Colors.white70) : null,
        filled: true,
        fillColor: Colors.white.withOpacity(0.08),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _categoryDropdown() {
    if (_loadingCategories) return const CircularProgressIndicator();

    return DropdownButtonFormField<int>(
      value: selectedCategoryId,
      validator: (v) => v == null ? "Select category" : null,
      dropdownColor: const Color(0xFF243B55),
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: "Select Category",
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Colors.white.withOpacity(0.08),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
      items: categories
          .map((cat) => DropdownMenuItem<int>(
        value: cat['id'],
        child: Text(cat['name'] ?? "Unknown"),
      ))
          .toList(),
      onChanged: (val) => setState(() => selectedCategoryId = val),
    );
  }

  Widget _saveButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: _saving ? null : _saveCollege,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF00A67C),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        child: _saving
            ? const CircularProgressIndicator(color: Colors.white)
            : const Text(
          "Save College",
          style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold),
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
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF141E30), Color(0xFF243B55)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
            child: Container(color: Colors.black.withOpacity(0.2)),
          ),

          /// 🔙 Back Button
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

          SafeArea(
            child: Center(
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 700),
                opacity: _animate ? 1 : 0,
                child: AnimatedSlide(
                  duration: const Duration(milliseconds: 700),
                  offset: _animate ? Offset.zero : const Offset(0, 0.15),
                  curve: Curves.easeOut,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Container(
                      width: width > 600 ? 450 : double.infinity,
                      padding: const EdgeInsets.all(25),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        color: Colors.white.withOpacity(0.08),
                        border: Border.all(color: Colors.white.withOpacity(0.2)),
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            const Text(
                              "Add College",
                              style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white),
                            ),
                            const SizedBox(height: 25),
                            _categoryDropdown(),
                            const SizedBox(height: 16),
                            _inputField(
                              controller: _collegeController,
                              label: "College Name",
                              icon: Icons.school,
                              validator: (v) => null, // validation via glass alert
                            ),
                            const SizedBox(height: 30),
                            _saveButton(),
                          ],
                        ),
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
}
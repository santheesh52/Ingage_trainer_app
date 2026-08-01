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
    if (!_formKey.currentState!.validate()) return;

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
        // clear form first then notify caller to refresh when dialog is dismissed
        _collegeController.clear();
        setState(() => selectedCategoryId = null);
        _formKey.currentState?.reset();
        _showCoolAlert("College added successfully", isSuccess: true, onDismiss: () => Navigator.pop(context, true));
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
  void _showCoolAlert(String message, {bool isSuccess = false, VoidCallback? onDismiss}) {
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
              Icon(
                isSuccess
                    ? Icons.check_circle_rounded
                    : Icons.warning_amber_rounded,
                size: 50,
                color:
                    isSuccess ? const Color(0xFF4ADE80) : Colors.orangeAccent,
              ),
              const SizedBox(height: 15),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5EEAD4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  if (onDismiss != null) onDismiss();
                },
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
      textInputAction: TextInputAction.next,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      autocorrect: false,
      enableSuggestions: false,
      textCapitalization: TextCapitalization.words,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        hintText: 'Enter $label',
        hintStyle: const TextStyle(color: Colors.white54),
        labelStyle: const TextStyle(color: Colors.white70),
        errorStyle: const TextStyle(
            color: Color(0xFFFFD166), fontWeight: FontWeight.w600),
        prefixIcon: icon != null ? Icon(icon, color: Colors.white70) : null,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.12),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.22)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFF5EEAD4), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFFFD166), width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFFFD166), width: 1.5),
        ),
      ),
    );
  }

  Widget _categoryDropdown() {
    if (_loadingCategories) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: Color(0xFF5EEAD4)),
      );
    }

    return DropdownButtonFormField<int>(
      value: selectedCategoryId,
      validator: (v) => v == null ? "Please select a category" : null,
      dropdownColor: const Color(0xFF1E3A5F),
      style: const TextStyle(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        labelText: "Select Category",
        hintText: "Choose category",
        hintStyle: const TextStyle(color: Colors.white54),
        labelStyle: const TextStyle(color: Colors.white70),
        errorStyle: const TextStyle(
            color: Color(0xFFFFD166), fontWeight: FontWeight.w600),
        prefixIcon: const Icon(Icons.category_outlined, color: Colors.white70),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.12),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.22)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFF5EEAD4), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFFFD166), width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFFFD166), width: 1.5),
        ),
      ),
      items: categories
          .map((cat) => DropdownMenuItem<int>(
                value: cat['id'],
                child: Text(cat['name'] ?? 'Unknown',
                    style: const TextStyle(color: Colors.white)),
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
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2.2),
              )
            : const Text(
                "Save College",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final formWidth = width > 700 ? 480.0 : width - 32.0;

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
            child: Container(color: Colors.black.withValues(alpha: 0.2)),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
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
                          color: Colors.white.withValues(alpha: 0.15),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                        ),
                        child:
                            const Icon(Icons.arrow_back, color: Colors.white),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 700),
                      opacity: _animate ? 1 : 0,
                      child: AnimatedSlide(
                        duration: const Duration(milliseconds: 700),
                        offset: _animate ? Offset.zero : const Offset(0, 0.15),
                        curve: Curves.easeOut,
                        child: SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: formWidth),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(30),
                                color: Colors.white.withValues(alpha: 0.08),
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.2)),
                              ),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Center(
                                      child: Text(
                                        "Add College",
                                        style: TextStyle(
                                          fontSize: width > 600 ? 24 : 22,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Center(
                                      child: Text(
                                        "Add new colleges quickly with clear details.",
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.white
                                              .withValues(alpha: 0.8),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    _categoryDropdown(),
                                    const SizedBox(height: 16),
                                    _inputField(
                                      controller: _collegeController,
                                      label: "College Name",
                                      icon: Icons.school,
                                      validator: (v) {
                                        if (v == null || v.trim().isEmpty) {
                                          return 'Please enter a college name';
                                        }
                                        return null;
                                      },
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
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

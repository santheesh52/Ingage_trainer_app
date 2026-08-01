import 'dart:ui';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../services/api_client.dart';

class AddTrainerPage extends StatefulWidget {
  const AddTrainerPage({super.key, required trainerData});

  @override
  State<AddTrainerPage> createState() => _AddTrainerPageState();
}

class _AddTrainerPageState extends State<AddTrainerPage> {
  final _formKey = GlobalKey<FormState>();

  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final Dio dio = ApiClient().dio;

  List<String> _roles = [];
  String? _selectedRole;

  bool _loadingRoles = true;
  bool _isSaving = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _animate = false;

  @override
  void initState() {
    super.initState();
    _fetchRoles();

    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) setState(() => _animate = true);
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  /// 🔥 Cool Glass Alert Dialog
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

  Future<void> _fetchRoles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("accessToken");

      final response = await dio.get(
        "/roles/",
        options: token != null
            ? Options(headers: {"Authorization": "Bearer $token"})
            : null,
      );

      if (response.statusCode == 200) {
        final rolesData = response.data['roles'] as List;
        setState(() {
          _roles = rolesData.map((e) => e['value'].toString()).toList();
          _loadingRoles = false;
        });
      }
    } catch (_) {
      setState(() => _loadingRoles = false);
    }
  }

  Future<void> _saveUser() async {
    if (!_formKey.currentState!.validate()) {
      _showCoolAlert("Please fix the form errors.");
      return;
    }

    if (_selectedRole == null) {
      _showCoolAlert("Please select a role.");
      return;
    }

    setState(() => _isSaving = true);

    final payload = {
      "username": _usernameController.text.trim(),
      "email": _emailController.text.trim(),
      "mobile": _phoneController.text.trim(),
      "role": _selectedRole,
      "password": _passwordController.text.trim(),
    };

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("accessToken");

      await dio.post(
        "/users/",
        data: payload,
        options: token != null
            ? Options(headers: {"Authorization": "Bearer $token"})
            : null,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("User Created Successfully")),
      );

      _formKey.currentState!.reset();
      setState(() => _selectedRole = null);

      // navigate back to list page so caller can refresh
      Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _inputField({
    required TextEditingController controller,
    required String label,
    required String? Function(String?) validator,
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
        fillColor: Colors.white.withValues(alpha: 0.08),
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
                      color: Colors.white.withValues(alpha: 0.15),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Icon(Icons.arrow_back,
                        color: Colors.white),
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
                        color: Colors.white.withValues(alpha: 0.08),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            const Text(
                              "Create Trainer",
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 25),

                            _inputField(
                              controller: _usernameController,
                              label: "Username",
                              validator: (v) =>
                              v == null || v.isEmpty
                                  ? "Enter Username"
                                  : null,
                              icon: Icons.person,
                            ),
                            const SizedBox(height: 16),

                            _inputField(
                              controller: _emailController,
                              label: "Email",
                              icon: Icons.email,
                              type: TextInputType.emailAddress,
                              validator: (v) {
                                if (v == null || v.isEmpty) {
                                  return "Enter Email";
                                }

                                final emailRegex = RegExp(
                                  r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                                );

                                if (!emailRegex.hasMatch(v.trim())) {
                                  return "Enter valid email address";
                                }

                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            _inputField(
                              controller: _phoneController,
                              label: "Mobile",
                              icon: Icons.phone,
                              type: TextInputType.phone,
                              validator: (v) {
                                if (v == null || v.isEmpty) {
                                  return "Enter Mobile";
                                }

                                final mobileRegex = RegExp(r'^[6-9]\d{9}$');

                                if (!mobileRegex.hasMatch(v.trim())) {
                                  return "Enter valid 10-digit mobile number";
                                }

                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            _loadingRoles
                                ? const CircularProgressIndicator()
                                : DropdownButtonFormField<String>(
                              value: _selectedRole,
                              dropdownColor:
                              const Color(0xFF243B55),
                              style: const TextStyle(
                                  color: Colors.white),
                              decoration: InputDecoration(
                                labelText: "Select Role",
                                labelStyle:
                                const TextStyle(
                                    color:
                                    Colors.white70),
                                filled: true,
                                fillColor: Colors.white
                                    .withValues(alpha: 0.08),
                                border:
                                OutlineInputBorder(
                                  borderRadius:
                                  BorderRadius.circular(
                                      18),
                                  borderSide:
                                  BorderSide.none,
                                ),
                              ),
                              items: _roles
                                  .map((role) =>
                                  DropdownMenuItem(
                                    value: role,
                                    child:
                                    Text(role),
                                  ))
                                  .toList(),
                              onChanged: (val) =>
                                  setState(() =>
                                  _selectedRole = val),
                              validator: (val) =>
                              val == null
                                  ? "Select a role"
                                  : null,
                            ),

                            const SizedBox(height: 16),

                            _inputField(
                              controller: _passwordController,
                              label: "Password",
                              validator: (v) =>
                              v == null || v.length < 6
                                  ? "Minimum 6 characters"
                                  : null,
                              icon: Icons.lock,
                              obscure: _obscurePassword,
                              suffix: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility
                                      : Icons.visibility_off,
                                  color: Colors.white70,
                                ),
                                onPressed: () => setState(() =>
                                _obscurePassword =
                                !_obscurePassword),
                              ),
                            ),
                            const SizedBox(height: 16),

                            _inputField(
                              controller:
                              _confirmPasswordController,
                              label: "Confirm Password",
                              validator: (v) =>
                              v !=
                                  _passwordController
                                      .text
                                  ? "Passwords do not match"
                                  : null,
                              icon: Icons.lock_outline,
                              obscure:
                              _obscureConfirmPassword,
                              suffix: IconButton(
                                icon: Icon(
                                  _obscureConfirmPassword
                                      ? Icons.visibility
                                      : Icons.visibility_off,
                                  color: Colors.white70,
                                ),
                                onPressed: () => setState(() =>
                                _obscureConfirmPassword =
                                !_obscureConfirmPassword),
                              ),
                            ),

                            const SizedBox(height: 30),

                            SizedBox(
                              width: double.infinity,
                              height: 55,
                              child: ElevatedButton(
                                onPressed: _isSaving
                                    ? null
                                    : _saveUser,
                                style:
                                ElevatedButton.styleFrom(
                                  backgroundColor:
                                  Colors.tealAccent[400],
                                  shape:
                                  RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius
                                        .circular(20),
                                  ),
                                ),
                                child: _isSaving
                                    ? const CircularProgressIndicator(
                                    color:
                                    Colors.black)
                                    : const Text(
                                  "Create User",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight:
                                    FontWeight.bold,
                                    color:
                                    Colors.black,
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
          ),
        ],
      ),
    );
  }
}

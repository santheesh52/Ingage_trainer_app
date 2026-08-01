import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/api_request/login_request.dart';
import '../../models/api_response/login_response.dart';
import '../../services/api_client.dart';
import '../../app/app_routes.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with TickerProviderStateMixin {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _isUsernameValid = false;
  bool _isPasswordValid = false;

  late final AnimationController _floatController;
  late final Animation<double> _floatAnimation;
  late final AnimationController _gradientController;
  late final Animation<Alignment> _alignmentAnimation;

  @override
  void initState() {
    super.initState();

    // Floating animation for Lottie
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _floatAnimation = Tween<double>(begin: 0, end: 20).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );

    // Gradient animation for button
    _gradientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _alignmentAnimation = AlignmentTween(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ).animate(
      CurvedAnimation(parent: _gradientController, curve: Curves.easeInOut),
    );

    // Real-time validation
    _usernameController.addListener(() {
      setState(() {
        _isUsernameValid = _usernameController.text.trim().isNotEmpty;
      });
    });
    _passwordController.addListener(() {
      setState(() {
        _isPasswordValid = _passwordController.text.trim().isNotEmpty;
      });
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _floatController.dispose();
    _gradientController.dispose();
    super.dispose();
  }

  // ================= LOGIN HANDLER =================
  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();

    if (!_isUsernameValid || !_isPasswordValid) {
      _showCoolAlert("Please enter username and password", isSuccess: false);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await ApiClient().dio.post(
        "/token/",
        data: LoginRequest(
          _usernameController.text.trim().toLowerCase(),
          _passwordController.text.trim(),
        ).toJson(),
      );

      if (response.statusCode == 200 && response.data != null) {
        final loginData = LoginResponse.fromJson(
          Map<String, dynamic>.from(response.data),
        );

        await _saveTokens(loginData);

        if (!mounted) return;

        _showCoolAlert("Login Successful!", isSuccess: true);

        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) _navigateByRole(loginData);
        });
      } else {
        _showCoolAlert("Invalid username or password", isSuccess: false);
      }
    } catch (e) {
      _showCoolAlert("Login failed. Please try again", isSuccess: false);
    }

    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _saveTokens(LoginResponse data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("accessToken", data.access);
    await prefs.setString("refreshToken", data.refresh);
  }

  void _navigateByRole(LoginResponse data) {
    String? route;
    Map<String, dynamic> args = {};

    switch (data.role.toLowerCase()) {
      case 'superadmin':
        route = AppRoutes.superAdminDashboard;
        break;
      case 'admin':
        route = AppRoutes.adminDashboard;
        break;
      case 'coordinator':
        route = AppRoutes.coordinatorDashboard;
        break;
      case 'team_lead':
        route = AppRoutes.teamLeadDashboard;
        args = {'teamLeadId': data.id};
        break;
      case 'trainer':
        route = AppRoutes.trainerDashboard;
        args = {'trainerId': data.id, 'trainerName': data.username};
        break;
      default:
        _showCoolAlert("Unauthorized role", isSuccess: false);
        return;
    }

    Navigator.pushReplacementNamed(context, route, arguments: args);
  }

  // ================= COOL ALERT =================
  void _showCoolAlert(String message, {bool isSuccess = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showGeneralDialog(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'CoolAlert',
        transitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (_, __, ___) => Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: 320,
                constraints: const BoxConstraints(maxWidth: 340),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.14),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSuccess
                            ? Colors.green.withValues(alpha: 0.12)
                            : Colors.red.withValues(alpha: 0.12),
                      ),
                      child: Icon(
                        isSuccess ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                        color: isSuccess ? Colors.green.shade700 : Colors.red.shade700,
                        size: 40,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isSuccess ? 'Success' : 'Alert',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 15, color: Colors.black87, height: 1.4),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isSuccess ? Colors.green.shade700 : Colors.red.shade700,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text(
                          'OK',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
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
        transitionBuilder: (_, anim1, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
          child: child,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 800;

    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF3AB75E), Color(0xFF1E6B43)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          Positioned(top: -80, left: -80, child: _buildCircle(150, Colors.white24)),
          Positioned(bottom: -100, right: -60, child: _buildCircle(200, Colors.white12)),
          Center(
            child: SingleChildScrollView(
              child: isDesktop
                  ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(child: _buildLottieIllustration()),
                  const SizedBox(width: 40),
                  Expanded(child: _buildLoginCard(isDesktop)),
                ],
              )
                  : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _buildLoginCard(isDesktop),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= LOTTIE ANIMATION WITH WEB FALLBACK =================
  Widget _buildLottieIllustration() {
    return AnimatedBuilder(
      animation: _floatAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, -_floatAnimation.value),
          child: Padding(
            padding: const EdgeInsets.all(40),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Use Lottie or fallback to static icon
                SizedBox(
                  height: 400,
                  child: Lottie.asset(
                    'lib/assets/lottie/login_animation.json',
                    repeat: true,
                    animate: true,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.login,
                      size: 120,
                      color: Colors.white70,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  "Welcome to Ingage Trainer Portal",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ================= LOGIN CARD =================
  Widget _buildLoginCard(bool isDesktop) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(36),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 40,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Welcome Back 👋",
            style: TextStyle(
              fontSize: isDesktop ? 36 : 28,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF101828),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Sign in to your account",
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: isDesktop ? 18 : 14,
            ),
          ),
          const SizedBox(height: 36),
          _buildTextField(
            controller: _usernameController,
            label: "Username",
            icon: Icons.person_outline,
            isValid: _isUsernameValid,
          ),
          const SizedBox(height: 20),
          _buildTextField(
            controller: _passwordController,
            label: "Password",
            icon: Icons.lock_outline,
            obscureText: _obscurePassword,
            toggleObscure: () => setState(() => _obscurePassword = !_obscurePassword),
            isValid: _isPasswordValid,
            showToggleIcon: true,
          ),
          const SizedBox(height: 36),
          SizedBox(
            width: double.infinity,
            height: 55,
            child: AnimatedBuilder(
              animation: _alignmentAnimation,
              builder: (context, child) {
                return ElevatedButton(
                  onPressed: _isLoading ? null : _handleLogin,
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: const [Color(0xFF3AB75E), Color(0xFF1E6B43)],
                        begin: _alignmentAnimation.value,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Container(
                      alignment: Alignment.center,
                      child: _isLoading
                          ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                          : const Text(
                        "LOGIN",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1,
                          color: Colors.white,
                        ),
                      ),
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

  // ================= HELPERS =================
  Widget _buildCircle(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    VoidCallback? toggleObscure,
    bool isValid = false,
    bool showToggleIcon = false,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: showToggleIcon
            ? IconButton(
          icon: Icon(
            obscureText
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: Colors.grey.shade600,
          ),
          onPressed: toggleObscure,
        )
            : isValid
            ? const Icon(Icons.check_circle, color: Colors.green)
            : controller.text.isEmpty
            ? null
            : const Icon(Icons.error, color: Colors.red),
        filled: true,
        fillColor: Colors.grey.shade100,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isValid
                ? Colors.green
                : controller.text.isEmpty
                ? Colors.grey.shade300
                : Colors.red,
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isValid
                ? Colors.green
                : controller.text.isEmpty
                ? Colors.blue
                : Colors.red,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}
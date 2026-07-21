import 'package:flutter/material.dart';

// ================= SPLASH & AUTH =================
import '../screens/splash/splash_page.dart';
import '../screens/auth/login_page.dart';

// ================= DASHBOARDS =================
import '../screens/superadmin/superadmin_dashboard.dart';
import '../screens/admin/admin_dashboard.dart';
import '../screens/coordinator/coordinator_dashboard.dart';
import '../screens/teamlead/teamlead_dashboard.dart';
import '../screens/trainer/trainer_dashboard.dart';

// ================= TRAINER MODULES =================
import '../screens/trainer/uploads/intime_photo_page.dart';
import '../screens/trainer/uploads/student_photo_page.dart';
import '../screens/trainer/uploads/intervention_upload_page.dart';
import '../screens/trainer/uploads/attendance_upload_page.dart';
import '../screens/trainer/uploads/out_time_photo_page.dart';

class AppRoutes {
  // ---------------- CORE ----------------
  static const String splash = '/splash';
  static const String login = '/login';

  // ---------------- DASHBOARDS ----------------
  static const String superAdminDashboard = '/superadmin_dashboard';
  static const String adminDashboard = '/admin_dashboard';
  static const String coordinatorDashboard = '/coordinator_dashboard';
  static const String teamLeadDashboard = '/teamlead_dashboard';
  static const String trainerDashboard = '/trainer_dashboard';

  // ---------------- TRAINER MODULES ----------------
  static const String trainerInTime = '/trainer/in_time';
  static const String studentPhotos = '/trainer/student_photos';
  static const String interventionUpload = '/trainer/intervention';
  static const String attendanceUpload = '/trainer/attendance';
  static const String trainerOutTime = '/trainer/out_time';

  // TeamLead modules
  static const teamLeadTrainerList = '/teamlead-trainer-list';
  static const teamLeadAttendance = '/teamlead-attendance';
  static const teamLeadReports = '/teamlead-reports';

  // ---------------- ROUTE GENERATOR ----------------
  static Route<dynamic> generateRoute(RouteSettings settings) {
    // ---------------- SAFE ARGUMENTS ----------------
    final dynamic argsRaw = settings.arguments;
    Map<String, dynamic> args = {};
    if (argsRaw != null && argsRaw is Map) {
      args = argsRaw.map((key, value) => MapEntry(key.toString(), value));
    }

    switch (settings.name) {
    // ===== SPLASH & LOGIN =====
      case splash:
        return _page(const SplashPage());
      case login:
        return _page(const LoginPage());

    // ===== DASHBOARDS =====
      case superAdminDashboard:
        return _page(const SuperAdminDashboard());
      case adminDashboard:
        return _page(const AdminDashboard());
      case coordinatorDashboard:
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        return _page(
          CoordinatorDashboardPage(
            coordinatorName: args['coordinatorName'] ?? "Bhargavi ",
            coordinatorId: args['coordinatorId'] ?? "CO1",
          ),
        ); // <-- no const here

      case teamLeadDashboard:
        final teamLeadId = args['teamLeadId']?.toString();
        if (teamLeadId == null || teamLeadId.isEmpty) {
          return _page(const Scaffold(
            body: Center(child: Text('TeamLeadId is missing')),
          ));
        }
        return _page(TeamLeadDashboardPage(teamLeadId: teamLeadId));

      case trainerDashboard:
        final int? trainerId = _toInt(args['trainerId']);
        final String? trainerName = args['trainerName']?.toString();

        if (trainerId == null || trainerId <= 0 || trainerName == null || trainerName.isEmpty) {
          return _page(const Scaffold(
            body: Center(child: Text('Trainer info missing')),
          ));
        }

        return _page(
          TrainerDashboard(
            trainerId: trainerId,
            trainerName: trainerName,
          ),
        );

    // ===== TRAINER MODULES =====
      case trainerInTime:
        return _page(
          InTimePhotoPage(
            trainerId: _toInt(args['trainerId']),
            courseId: _toInt(args['courseId']),
            collegeId: _toInt(args['collegeId']),
            inchargeId: _toInt(args['teamLeadId']),
          ),
        );
      case studentPhotos:
        return _page(
          StudentPhotoPage(
            trainerId: _toInt(args['trainerId']),
            courseId: _toInt(args['courseId']),
            collegeId: _toInt(args['collegeId']),
            teamLeadId: _toInt(args['teamLeadId']),
          ),
        );
      case interventionUpload:
        return _page(
          InterventionUploadPage(
            interventionId: _toInt(args['interventionId']),
            courseId: _toInt(args['courseId']),
            collegeId: _toInt(args['collegeId']),
            // inchargeId: _toInt(args['inchargeId']),
          ),
        );
      case attendanceUpload:
        return _page(
          AttendanceUploadPage(
            sessionId: _toInt(args['sessionId']),
            courseId: _toInt(args['courseId']),
            collegeId: _toInt(args['collegeId']),
            // inchargeId: _toInt(args['inchargeId']),
          ),
        );
      case trainerOutTime:
        return _page(
          OutTimePhotoPage(
            trainerId: _toInt(args['trainerId']),
            courseId: _toInt(args['courseId']),
            collegeId: _toInt(args['collegeId']),
            // inchargeId: _toInt(args['inchargeId']),
          ),
        );

    // ===== DEFAULT =====
      default:
        return _page(
          const Scaffold(
            body: Center(child: Text('Page not found')),
          ),
        );
    }
  }

  // ---------------- HELPERS ----------------
  static MaterialPageRoute _page(Widget page) {
    return MaterialPageRoute(builder: (_) => page);
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

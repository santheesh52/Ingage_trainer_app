import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

class TrainerDetailsPage extends StatefulWidget {
  final Map trainer;
  final List<Map<String, dynamic>> allSessions;

  const TrainerDetailsPage({
    super.key,
    required this.trainer,
    required this.allSessions,
  });

  @override
  State<TrainerDetailsPage> createState() => _TrainerDetailsPageState();
}

class _TrainerDetailsPageState extends State<TrainerDetailsPage> {
  String? selectedCollege;
  List<Map<String, dynamic>> filteredSessions = [];
  Map<String, dynamic>? selectedSession;

  bool uploaded(String? url) => url != null && url.isNotEmpty;

  // ===================== SESSION FILTER =====================
  void refreshSessions() {
    if (selectedCollege != null) {
      filteredSessions = widget.allSessions
          .where((s) => s["college_name"] == selectedCollege)
          .toList()
        ..sort((a, b) =>
            (b["session_date"] ?? "").compareTo(a["session_date"] ?? ""));
      selectedSession = null;
      setState(() {});
    }
  }

  // ===================== VIEWERS =====================
  void openImage(BuildContext context, String url, String title) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ImageViewerPage(imageUrl: url, title: title),
      ),
    );
  }

  void openPdf(BuildContext context, String url, String title) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PdfViewerPage(pdfUrl: url, title: title),
      ),
    );
  }

  // ===================== FILE CARD =====================
  Widget fileCard(BuildContext context, String title, String? url, IconData icon,
      {bool isPdf = false}) {
    final isUploaded = uploaded(url);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(blurRadius: 12, color: Colors.black.withValues(alpha: 0.05))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.indigo.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.blue),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          ),
          isUploaded
              ? IconButton(
            icon: const Icon(Icons.check_circle, color: Colors.green),
            onPressed: () {
              if (isPdf) openPdf(context, url!, title);
              else openImage(context, url!, title);
            },
          )
              : const Icon(Icons.error, color: Colors.red),
        ],
      ),
    );
  }

  // ===================== COLLEGE DROPDOWN =====================
  Widget collegeDropdown() {
    final colleges = widget.allSessions
        .map((s) => s["college_name"] as String? ?? "")
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          const Text("Select College: ", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonFormField<String>(
              isExpanded: true,
              value: selectedCollege,
              items: colleges
                  .map((c) => DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (val) {
                selectedCollege = val;
                refreshSessions();
              },
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===================== SESSIONS LIST =====================
  Widget sessionsList() {
    if (selectedCollege == null || filteredSessions.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Text("No sessions available for the selected college."),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: filteredSessions.map((session) {
        final sessionDate = session["session_date"] ?? "-";
        final isSelected = selectedSession == session;

        return GestureDetector(
          onTap: () => setState(() => selectedSession = session),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 6),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSelected ? Colors.blue.withValues(alpha: 0.2) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(session["trainer_username"] ?? "-", overflow: TextOverflow.ellipsis)),
                Text(sessionDate, style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // ===================== BUILD =====================
  @override
  Widget build(BuildContext context) {
    final trainerName = widget.trainer["trainer_username"] ?? "-";

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: Text(trainerName),
        backgroundColor: const Color(0xFF6366F1),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF3B82F6)]),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person, color: Colors.indigo),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(trainerName,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            collegeDropdown(),
            const SizedBox(height: 10),
            sessionsList(),
            if (selectedSession != null) ...[
              const SizedBox(height: 30),
              const Text("Session Uploads", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 15),
              fileCard(context, "InTime Photo", selectedSession?["intime_photo"], Icons.login),
              fileCard(context, "Student Photo", selectedSession?["student_photo"], Icons.groups),
              fileCard(context, "Intervention Sheet", selectedSession?["intervention_sheet"], Icons.description),
              fileCard(context, "Attendance PDF", selectedSession?["student_attendance_pdf"], Icons.picture_as_pdf, isPdf: true),
              fileCard(context, "OutTime Photo", selectedSession?["outtime_photo"], Icons.logout),
            ]
          ],
        ),
      ),
    );
  }
}

// ==================== IMAGE VIEWER ====================
class ImageViewerPage extends StatelessWidget {
  final String imageUrl;
  final String title;

  const ImageViewerPage({super.key, required this.imageUrl, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: Text(title), backgroundColor: Colors.black),
      body: Center(child: InteractiveViewer(child: Image.network(imageUrl))),
    );
  }
}

// ==================== PDF VIEWER ====================
class PdfViewerPage extends StatelessWidget {
  final String pdfUrl;
  final String title;

  const PdfViewerPage({super.key, required this.pdfUrl, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), backgroundColor: const Color(0xFF6366F1)),
      body: SfPdfViewer.network(pdfUrl),
    );
  }
}

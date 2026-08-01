import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import '../../../services/api_client.dart';
import 'add_course_page.dart';
import '../../auth/login_page.dart';

class CourseListPage extends StatefulWidget {
  const CourseListPage({super.key});

  @override
  State<CourseListPage> createState() => _CourseListPageState();
}

class _CourseListPageState extends State<CourseListPage>
    with SingleTickerProviderStateMixin {
  final Dio dio = ApiClient().dio;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  AnimationController? _bgController;

  List<dynamic> courseList = [];
  List<dynamic> filteredList = [];

  bool hasMore = true;
  bool isFetching = false;

  int page = 1;
  final int limit = 10;

  static const Color primaryColor = Color(0xFF00C896);

  @override
  void initState() {
    super.initState();

    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);

    fetchCourses();

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 150 &&
          hasMore &&
          !isFetching) {
        page++;
        fetchCourses();
      }
    });

    _searchController.addListener(_applySearch);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _bgController?.dispose();
    super.dispose();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("accessToken");
  }

  Future<void> fetchCourses({bool refresh = false}) async {
    if (isFetching) return;

    if (refresh) {
      page = 1;
      courseList.clear();
      hasMore = true;
    }

    isFetching = true;

    try {
      final token = await _getToken();

      final response = await dio.get(
        "/courses/",
        queryParameters: {"page": page, "limit": limit},
        options: token != null
            ? Options(headers: {"Authorization": "Bearer $token"})
            : null,
      );

      if (response.statusCode == 200) {
        final List<dynamic> results =
            response.data["results"] as List<dynamic>? ?? [];

        courseList.addAll(results);
        hasMore = results.length == limit;

        if (!mounted) return;

        setState(() {
          filteredList = List.from(courseList);
        });

        _applySearch();
      }
    } catch (e) {
      debugPrint("Fetch error: $e");
    }

    isFetching = false;
  }

  Future<void> _deleteCourse(int id) async {
    final token = await _getToken();

    try {
      await dio.delete(
        "/courses/$id/",
        options: Options(headers: {"Authorization": "Bearer $token"}),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Course deleted successfully")),
      );

      await fetchCourses(refresh: true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Delete failed")),
      );
    }
  }

  void _applySearch() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      filteredList = courseList.where((course) {
        final title = course['title']?.toLowerCase() ?? "";
        return title.contains(query);
      }).toList();
    });
  }

  Future<void> _onRefresh() async {
    await fetchCourses(refresh: true);
  }

  Future<void> _navigateToAddCourse() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddCoursePage()),
    );

    if (!mounted) return;

    if (result == true) {
      await fetchCourses(refresh: true);
    }
  }

  Widget _animatedBackground() {
    if (_bgController == null) {
      return Container(color: const Color(0xFF0F2027));
    }

    return AnimatedBuilder(
      animation: _bgController!,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1 + _bgController!.value * 2, -1),
              end: Alignment(1 - _bgController!.value * 2, 1),
              colors: const [
                Color(0xFF0F2027),
                Color(0xFF203A43),
                Color(0xFF2C5364),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _header() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            "Courses",
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.refresh, color: Colors.white),
          onPressed: _onRefresh,
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: _navigateToAddCourse,
          child: Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: Colors.white.withValues(alpha: 0.2),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
              ),
            ),
            child: const Row(
              children: [
                Icon(Icons.add, color: Colors.white, size: 18),
                SizedBox(width: 6),
                Text(
                  "Add Course",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _glassCard(dynamic course) {
    final title = course['title']?.toString() ?? "";
    final category =
        course['category_detail']?['name']?.toString() ?? "";
    final id = course['id'];

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              color: Colors.white.withValues(alpha: 0.12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                Container(
                  height: 62,
                  width: 62,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF00A67C),
                        Color(0xFF00C896),
                      ],
                    ),
                  ),
                  child: const Icon(Icons.book, color: Colors.white),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        category,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                  onPressed: () => _deleteCourse(id),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
        return false;
      },
      child: Scaffold(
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
                    _searchBar(),
                    const SizedBox(height: 25),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _onRefresh,
                        color: primaryColor,
                        backgroundColor: Colors.white,
                        child: ListView.builder(
                          controller: _scrollController,
                          physics:
                          const BouncingScrollPhysics(),
                          itemCount: filteredList.length,
                          itemBuilder: (context, index) {
                            return _glassCard(
                                filteredList[index]);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _searchBar() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Colors.white.withValues(alpha: 0.15),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
            ),
          ),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white),
            cursorColor: Colors.white,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: "Search courses...",
              hintStyle: TextStyle(color: Colors.white70),
              border: InputBorder.none,
              prefixIcon: Icon(Icons.search, color: Colors.white70),
            ),
          ),
        ),
      ),
    );
  }
}
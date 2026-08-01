import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import '../../../services/api_client.dart';
import 'add_trainer_page.dart'; // Make sure this file exists

class TrainerListPage extends StatefulWidget {
  const TrainerListPage({super.key});

  @override
  State<TrainerListPage> createState() => _TrainerListPageState();
}

class _TrainerListPageState extends State<TrainerListPage>
    with SingleTickerProviderStateMixin {
  final Dio dio = ApiClient().dio;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  late AnimationController _bgController;

  List<dynamic> trainerList = [];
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

    fetchTrainers();

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 150 &&
          hasMore &&
          !isFetching) {
        page++;
        fetchTrainers();
      }
    });

    _searchController.addListener(_applySearch);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _bgController.dispose();
    super.dispose();
  }

  // ================= TOKEN =================
  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("accessToken");
  }

  // ================= FETCH =================
  Future<void> fetchTrainers({bool refresh = false}) async {
    if (isFetching) return;

    if (refresh) {
      page = 1;
      trainerList.clear();
      hasMore = true;
    }

    isFetching = true;

    try {
      final token = await _getToken();

      final response = await dio.get(
        "/users/",
        queryParameters: {"page": page, "limit": limit},
        options: token != null
            ? Options(headers: {"Authorization": "Bearer $token"})
            : null,
      );

      if (response.statusCode == 200) {
        final List<dynamic> results = response.data["results"] ?? [];

        trainerList.addAll(results);
        hasMore = results.length == limit;

        if (!mounted) return;
        setState(() {
          filteredList = List.from(trainerList);
        });
        _applySearch();
      }
    } catch (e) {
      debugPrint("Fetch error: $e");
    }

    isFetching = false;
  }

  // ================= DELETE =================
  Future<void> _deleteTrainer(int id) async {
    final token = await _getToken();

    try {
      await dio.delete(
        "/users/$id/",
        options: Options(headers: {"Authorization": "Bearer $token"}),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Trainer deleted successfully")),
      );

      await fetchTrainers(refresh: true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Delete failed")),
      );
    }
  }

  void _confirmDelete(int id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Confirm Delete"),
        content: const Text("Are you sure you want to delete this trainer?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteTrainer(id);
            },
            child: const Text(
              "Delete",
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }

  // ================= SEARCH =================
  void _applySearch() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      filteredList = trainerList.where((trainer) {
        final username = trainer['username']?.toLowerCase() ?? "";
        final email = trainer['email']?.toLowerCase() ?? "";
        return username.contains(query) || email.contains(query);
      }).toList();
    });
  }

  Future<void> _onRefresh() async {
    await fetchTrainers(refresh: true);
  }

  // ================= NAVIGATE TO ADD =================
  Future<void> _navigateToAddTrainer() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddTrainerPage(trainerData: {}), // Pass empty map
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await fetchTrainers(refresh: true);
    }
  }

  // ================= UI =================
  Widget _animatedBackground() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (_, __) {
        return Container(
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
        );
      },
    );
  }

  Widget _header() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            "Trainers",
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
          onTap: _navigateToAddTrainer,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                  "Add Trainer",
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

  Widget _trainerCard(dynamic trainer) {
    final username = trainer['username'] ?? "";
    final email = trainer['email'] ?? "";
    final id = trainer['id'];

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(25),
              color: Colors.white.withValues(alpha: 0.12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: primaryColor,
                  child: Text(
                    username.isNotEmpty ? username[0].toUpperCase() : "?",
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        username,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                  onPressed: () => _confirmDelete(id),
                )
              ],
            ),
          ),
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
            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          ),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white),
            cursorColor: Colors.white,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: "Search trainers...",
              hintStyle: TextStyle(color: Colors.white70),
              border: InputBorder.none,
              prefixIcon: Icon(Icons.search, color: Colors.white70),
            ),
          ),
        ),
      ),
    );
  }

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
                  _searchBar(),
                  const SizedBox(height: 25),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _onRefresh,
                      color: primaryColor,
                      backgroundColor: Colors.white,
                      child: ListView.builder(
                        controller: _scrollController,
                        physics: const BouncingScrollPhysics(),
                        itemCount: filteredList.length,
                        itemBuilder: (_, index) =>
                            _trainerCard(filteredList[index]),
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
// lib/viewmodels/psl_viewmodel.dart
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../core/constants/api_constants.dart';

class PSLViewModel extends ChangeNotifier {
  bool _isLoading = false;
  List<dynamic> _latestNews = [];
  List<dynamic> _topScorers = [];
  List<dynamic> _liveMatches = [];
  List<dynamic> _upcomingSchedule = []; // Moved fixtures here
  Map<String, dynamic> _quickStats = {};

  bool get isLoading => _isLoading;
  List<dynamic> get latestNews => _latestNews;
  List<dynamic> get topScorers => _topScorers;
  List<dynamic> get liveMatches => _liveMatches;
  List<dynamic> get upcomingSchedule => _upcomingSchedule;
  Map<String, dynamic> get quickStats => _quickStats;

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    await Future.wait([
      //fetchLatestNews(),
      fetchTopScorers(),
      fetchLiveMatches(),
      fetchRealNews(),
      fetchSchedule(), // The old "news" logic
    ]);

    await calculateQuickStats();
    _isLoading = false;
    notifyListeners();
  }

  /*Future<void> fetchLatestNews() async {
    try {
      // Using fixtures as news source
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}fixtures?date=${_getTodayDate()}&league=39&season=2024'),
        headers: ApiConstants.headers,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _latestNews = data['response'] ?? [];
      }
    } catch (e) {
      debugPrint('Error fetching news: $e');
      _latestNews = [];
    }
  }*/

  Future<void> fetchRealNews() async {
    try {
      // Added a timestamp to the URL to bypass caching and get fresh news
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final response = await http.get(
        Uri.parse('https://api.rss2json.com/v1/api.json?rss_url=https://www.skysports.com/rss/12040&t=$timestamp'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List items = data['items'] ?? [];

        _latestNews = items.map((item) => {
          'title': item['title'],
          'description': item['description'],
          'urlToImage': item['enclosure']?['link'] ?? item['thumbnail'],
          'url': item['link'],
          'publishedAt': item['pubDate'],
        }).toList();

        // Sort news by date descending (Newest first)
        _latestNews.sort((a, b) => b['publishedAt'].compareTo(a['publishedAt']));
      }
    } catch (e) {
      debugPrint('Error fetching real news: $e');
    }
  }

  // lib/viewmodels/psl_viewmodel.dart

// Ensure it returns Future<void>, not just void
  Future<void> refreshData() async {
    _isLoading = true;
    notifyListeners();

    await initialize(); // This must also be awaited

    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchSchedule() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}fixtures?league=39&next=10'),
        headers: ApiConstants.headers,
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _upcomingSchedule = data['response'] ?? [];
      }
    } catch (e) {
      debugPrint('Error fetching schedule: $e');
    }
  }

  Future<void> fetchTopScorers() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}players/topscorers?season=2024&league=39'),
        headers: ApiConstants.headers,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _topScorers = data['response'] ?? [];
      }
    } catch (e) {
      debugPrint('Error fetching top scorers: $e');
      _topScorers = [];
    }
  }

  Future<void> fetchLiveMatches() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}fixtures?live=all'),
        headers: ApiConstants.headers,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _liveMatches = data['response'] ?? [];
      }
    } catch (e) {
      debugPrint('Error fetching live matches: $e');
      _liveMatches = [];
    }
  }

  Future<void> calculateQuickStats() async {
    try {
      // Get today's matches
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}fixtures?date=${_getTodayDate()}'),
        headers: ApiConstants.headers,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final todayMatches = data['response'] ?? [];

        _quickStats = {
          'matchesToday': todayMatches.length,
          'liveMatches': _liveMatches.length,
          'goalsToday': _calculateTotalGoals(todayMatches),
          'topScorer': _getTopScorerName(),
        };
      }
    } catch (e) {
      debugPrint('Error calculating quick stats: $e');
      _quickStats = {
        'matchesToday': 0,
        'liveMatches': 0,
        'goalsToday': 0,
        'topScorer': 'N/A',
      };
    }
  }

  String _getTodayDate() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  int _calculateTotalGoals(List<dynamic> matches) {
    int totalGoals = 0;
    for (var match in matches) {
      final goals = match['goals'] ?? {};

      // Explicitly cast to int
      final homeGoals = (goals['home'] as int?) ?? 0;
      final awayGoals = (goals['away'] as int?) ?? 0;

      totalGoals += homeGoals + awayGoals;
    }
    return totalGoals;
  }

  String _getTopScorerName() {
    if (_topScorers.isEmpty) return 'N/A';
    final topPlayer = _topScorers.first;
    return topPlayer['player']['name'] ?? 'N/A';
  }
}

// lib/viewmodels/match_viewmodel.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/api_constants.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class MatchViewModel extends ChangeNotifier {
  List<DateTime> dates = [];
  DateTime selectedDate = DateTime.now();
  bool isLoading = false;
  Map<String, dynamic>? selectedMatchDetails;
  int currentViewedSeason = DateTime.now().year;
  List<int> availableSeasons = [2026, 2025, 2024, 2023, 2022];
  List<dynamic> fixtures = [];      // For the Games/Dates screen
  List<dynamic> liveFixtures = [];  // Specifically for the Live screen

  int? selectedLeagueId;
  List<dynamic> availableLeagues = [];
  List<dynamic> filteredLeagues = []; // For the search functionality
  List<int> favoriteLeagueIds = []; // Stores IDs of favorite leagues
  List<dynamic> standings = [];
  List<dynamic> scorers = [];
  bool isLeagueLoading = false;
  int? _selectedTeamId;
  String? _selectedTeamName;
  // Getters to access the current filter state
  int? get selectedTeamId => _selectedTeamId;
  String? get selectedTeamName => _selectedTeamName;

  Timer? _liveTimer;
  bool isLiveMode = false;

  Future<void> initialize() async {
    _generateDates();
    await fetchLeagues();
    await fetchFixtures();
    // If you want live data immediately on app start:
    await fetchLiveMatches();
  }

  void _generateDates() {
    final today = DateTime.now();
    dates = List.generate(10, (index) => today.add(Duration(days: index)));
  }

  Future<void> fetchLeagues() async {
    // FIX 3: Immediate display if already loaded (Caching)
    if (availableLeagues.isNotEmpty) return;

    try {
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}leagues?current=true'),
        headers: ApiConstants.headers,
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        availableLeagues = data['response'] ?? [];
        availableLeagues.sort((a, b) =>
            (a['league']['name'] as String).compareTo(b['league']['name'] as String));
        filteredLeagues = List.from(availableLeagues);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error fetching leagues: $e');
    }
  }


  /*Future<void> fetchLeagueDetails(int leagueId) async {
    isLeagueLoading = true;
    standings = [];
    scorers = [];
    fixtures = [];
    notifyListeners();

    final int currentYear = DateTime.now().year;

    try {
      // Use Future.wait to ensure all data is synced before UI shows up
      await Future.wait([
        _getStandings(leagueId, currentYear),
        _getScorers(leagueId, currentYear),
        _fetchLeagueSpecificFixtures(leagueId),
      ]);
    } catch (e) {
      debugPrint('--- Error in fetchLeagueDetails: $e ---');
    } finally {
      isLeagueLoading = false;
      notifyListeners();
    }
  }*/
  Future<void> fetchLeagueDetails(int leagueId, {int? season}) async {
    isLeagueLoading = true;
    if (season != null) currentViewedSeason = season;

    standings = [];
    scorers = [];
    fixtures = [];
    notifyListeners();

    try {
      await Future.wait([
        _getStandings(leagueId, currentViewedSeason),
        _getScorers(leagueId, currentViewedSeason),
        _fetchLeagueSpecificFixtures(leagueId, season: currentViewedSeason),
      ]);
    } catch (e) {
      debugPrint('--- Error in fetchLeagueDetails: $e ---');
    } finally {
      isLeagueLoading = false;
      notifyListeners();
    }
  }

  // Helper to build the Form Guide UI (W D L)
  Widget buildFormIcons(String? formString) {
    if (formString == null || formString.isEmpty) return const SizedBox();

    // Take last 5 matches
    List<String> formList = formString.split('').reversed.take(5).toList().reversed.toList();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: formList.map((char) {
        Color color;
        if (char == 'W') color = Colors.green;
        else if (char == 'D') color = Colors.grey;
        else color = Colors.red;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 1),
          width: 14,
          height: 14,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Center(
            child: Text(char, style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
          ),
        );
      }).toList(),
    );
  }

  Future<void> _getStandings(int leagueId, int season) async {
    try {
      final url = '${ApiConstants.baseUrl}standings?league=$leagueId&season=$season';
      debugPrint('URL Standings: $url');

      final response = await http.get(Uri.parse(url), headers: ApiConstants.headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['response'] != null && data['response'].isNotEmpty) {
          standings = data['response'][0]['league']['standings'][0];
        }
      }
    } catch (e) {
      debugPrint('Exception in _getStandings: $e');
    }
  }

  Future<void> _getScorers(int leagueId, int season) async {
    try {
      final url = '${ApiConstants.baseUrl}players/topscorers?league=$leagueId&season=$season';
      debugPrint('URL Scorers: $url');

      final response = await http.get(Uri.parse(url), headers: ApiConstants.headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        scorers = data['response'] ?? [];
      }
    } catch (e) {
      debugPrint('Exception in _getScorers: $e');
    }
  }

  // New specific method for League Detail Matches
  /*Future<void> _fetchLeagueSpecificFixtures(int leagueId) async {
    try {
      // Fetches the next 20 matches for this specific league
      final url = '${ApiConstants.baseUrl}fixtures?league=$leagueId&next=20';
      debugPrint('URL League Matches: $url');

      final response = await http.get(Uri.parse(url), headers: ApiConstants.headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        fixtures = data['response'] ?? [];
      }
    } catch (e) {
      debugPrint('Exception in _fetchLeagueSpecificFixtures: $e');
    }
  }*/
  Future<void> _fetchLeagueSpecificFixtures(int leagueId, {int? season}) async {
    // Note: API-Football fixtures endpoint works best with season or next/last
    String url = '${ApiConstants.baseUrl}fixtures?league=$leagueId';
    url += season != null ? '&season=$season' : '&next=20';

    try {
      final response = await http.get(Uri.parse(url), headers: ApiConstants.headers);
      if (response.statusCode == 200) {
        fixtures = jsonDecode(response.body)['response'] ?? [];
      }
    } catch (e) {
      debugPrint('Fixtures error: $e');
    }
  }


  // Toggle Favorite
  void toggleFavorite(int leagueId) {
    if (favoriteLeagueIds.contains(leagueId)) {
      favoriteLeagueIds.remove(leagueId);
    } else {
      favoriteLeagueIds.add(leagueId);
    }
    notifyListeners();
  }

  // Get only favorite leagues from the master list
  List<dynamic> get favoriteLeagues {
    return availableLeagues.where((item) =>
        favoriteLeagueIds.contains(item['league']['id'])).toList();
  }

  // Helper to filter leagues locally for the search bar
  void filterLeagues(String query) {
    if (query.isEmpty) {
      filteredLeagues = List.from(availableLeagues);
    } else {
      filteredLeagues = availableLeagues.where((item) {
        final name = item['league']['name'].toString().toLowerCase();
        return name.contains(query.toLowerCase());
      }).toList();
    }
    notifyListeners();
  }

  // --- Main Fixtures (Dates) ---
  /*Future<void> fetchFixtures() async {
    isLoading = true;
    notifyListeners();

    final formattedDate = DateFormat('yyyy-MM-dd').format(selectedDate);
    String url = '${ApiConstants.baseUrl}fixtures?date=$formattedDate';

    if (selectedLeagueId != null) {
      url += '&league=$selectedLeagueId';
    }

    try {
      final response = await http.get(Uri.parse(url), headers: ApiConstants.headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        fixtures = data['response'] ?? [];
      }
    } catch (e) {
      fixtures = [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }*/
  // Update fetchFixtures to include the team filter
  Future<void> fetchFixtures() async {
    isLoading = true;
    notifyListeners();

    final formattedDate = DateFormat('yyyy-MM-dd').format(selectedDate);

    // Logic: If a team is selected, we fetch by team. Otherwise, we fetch by date/league.
    String url;
    if (_selectedTeamId != null) {
      url = '${ApiConstants.baseUrl}fixtures?team=$_selectedTeamId&next=20';
    } else {
      url = '${ApiConstants.baseUrl}fixtures?date=$formattedDate';
      if (selectedLeagueId != null) {
        url += '&league=$selectedLeagueId';
      }
    }

    try {
      final response = await http.get(Uri.parse(url), headers: ApiConstants.headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        fixtures = data['response'] ?? [];
      }
    } catch (e) {
      fixtures = [];
      debugPrint('Fixtures error: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // --- Live Matches Logic ---
  Future<void> fetchLiveMatches() async {
    // Only show loading if we don't have data yet (prevents flicker on background refresh)
    if (liveFixtures.isEmpty) {
      isLoading = true;
      notifyListeners();
    }

    String url = '${ApiConstants.baseUrl}fixtures?live=all';

    // Apply league filter to live matches too!
    if (selectedLeagueId != null) {
      url += '&league=$selectedLeagueId';
    }

    try {
      final response = await http.get(Uri.parse(url), headers: ApiConstants.headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        liveFixtures = data['response'] ?? [];
      }
    } catch (e) {
      debugPrint('Error fetching live matches: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // 2. ADD THIS METHOD
  /*Future<void> fetchMatchDetails(int fixtureId) async {
    // Reset details so the loader shows up in the UI
    selectedMatchDetails = null;
    notifyListeners();

    try {
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}fixtures?id=$fixtureId'),
        headers: ApiConstants.headers,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // The API returns a list in 'response', we take the first item
        if (data['response'] != null && data['response'].isNotEmpty) {
          selectedMatchDetails = data['response'][0];
        }
      }
    } catch (e) {
      debugPrint('Error fetching match details: $e');
      selectedMatchDetails = null;
    } finally {
      notifyListeners();
    }
  }*/

  Future<void> fetchMatchDetails(int fixtureId) async {
    selectedMatchDetails = null;
    notifyListeners();

    try {
      // Fetch main details
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}fixtures?id=$fixtureId'),
        headers: ApiConstants.headers,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['response'] != null && data['response'].isNotEmpty) {
          Map<String, dynamic> matchObj = data['response'][0];

          // NEW: Fetch Predictions for the Win Probability Bar
          final predRes = await http.get(
            Uri.parse('${ApiConstants.baseUrl}predictions?fixture=$fixtureId'),
            headers: ApiConstants.headers,
          );

          if (predRes.statusCode == 200) {
            final predData = jsonDecode(predRes.body);
            if (predData['response'] != null && predData['response'].isNotEmpty) {
              // Injecting prediction data into the match object
              matchObj['predictions'] = predData['response'][0]['predictions'];
            }
          }

          selectedMatchDetails = matchObj;
        }
      }
    } catch (e) {
      debugPrint('Error fetching match details: $e');
    } finally {
      notifyListeners();
    }
  }

  void updateSelectedDate(DateTime date) {
    selectedDate = date;
    fetchFixtures();
  }

  void updateSelectedLeague(int? leagueId) {
    selectedLeagueId = leagueId;
    // Refresh both lists so both screens are updated
    fetchFixtures();
    fetchLiveMatches();
  }

  void toggleLiveMode() {
    isLiveMode = !isLiveMode;
    if (isLiveMode) {
      _startLiveUpdates();
    } else {
      _cancelLiveTimer();
    }
    notifyListeners();
  }

  /*void _startLiveUpdates() {
    _liveTimer?.cancel();
    fetchLiveMatches(); // Fetch immediately
    _liveTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      fetchLiveMatches();
    });
  }*/

  void _startLiveUpdates() {
    _liveTimer?.cancel();
    fetchLiveMatches(); // Initial fetch

    _liveTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      fetchLiveMatches(); // Updates the main list

      // NEW: Auto-sync the open details sheet if the match is live
      if (selectedMatchDetails != null) {
        final status = selectedMatchDetails!['fixture']?['status']?['short'];
        if (['1H', '2H', 'HT', 'LIVE'].contains(status)) {
          // Re-fetch details to update scores/events/probability in real-time
          fetchMatchDetails(selectedMatchDetails!['fixture']['id']);
        }
      }
    });
  }

  // In match_viewmodel.dart
  List<dynamic> get allSearchableItems {
    // Combine teams from matches, leagues, and players into one list
    // Each item should ideally be a map or a model with a 'type' flag
    return [
      ...availableLeagues.map((l) => {'name': l['league']['name'], 'type': 'League', 'data': l}),
      // Add logic here to extract unique teams and players from your data
    ];
  }

  void filterByTeam(int teamId) {
    _selectedTeamId = teamId;
    // We clear the league filter when a specific team is selected to avoid conflicts
    selectedLeagueId = null;

    // Refresh the data
    fetchFixtures();
    notifyListeners();
  }

  void clearFilters() {
    _selectedTeamId = null;
    _selectedTeamName = null;
    selectedLeagueId = null;
    fetchFixtures();
    fetchLiveMatches();
    notifyListeners();
  }

  void _cancelLiveTimer() {
    _liveTimer?.cancel();
    _liveTimer = null;
  }

  @override
  void dispose() {
    _cancelLiveTimer();
    super.dispose();
  }
}

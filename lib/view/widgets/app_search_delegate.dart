import 'package:flutter/material.dart';
import 'package:football_updates/view/screens/league_detail_view.dart';
import 'package:provider/provider.dart';

import '../viewmodels/match_viewmodel.dart';

class AppSearchDelegate extends SearchDelegate {
  final List<dynamic> searchItems;

  AppSearchDelegate({required this.searchItems});

  // 1. THIS ADDS THE HINT TEXT
  @override
  String get searchFieldLabel => 'Search teams, leagues, or players...';

  // 2. OPTIONAL: Style the search bar text and hint
  @override
  ThemeData appBarTheme(BuildContext context) {
    final theme = Theme.of(context);

    return theme.copyWith(
      // 1. Sets the AppBar background (matches your global theme)
      appBarTheme: theme.appBarTheme,

      // 2. This forces the typing text to be white
      textTheme: theme.textTheme.copyWith(
        titleLarge: const TextStyle(
          color: Colors.white,
          fontSize: 18,
        ),
      ),

      // 3. This forces the search bar's input decoration (hint text) to be white/grey
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: TextStyle(color: Colors.white.withOpacity(0.6)),
        border: InputBorder.none,
      ),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () => query = '',
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) => _buildSearchResults(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildSearchResults(context);

  Widget _buildSearchResults(BuildContext context) {
    final theme = Theme.of(context);

    final results = searchItems.where((item) {
      final name = item['name'].toString().toLowerCase();
      return name.contains(query.toLowerCase());
    }).toList();

    if (results.isEmpty && query.isNotEmpty) {
      return Center(
        child: Text(
          'No results found for "$query"',
          style: TextStyle(color: theme.textTheme.bodySmall?.color),
        ),
      );
    }

    return Container(
      color: theme.scaffoldBackgroundColor, // Ensure list background is themed
      child: ListView.builder(
        itemCount: results.length,
        itemBuilder: (context, index) {
          final item = results[index];
          return ListTile(
            leading: Icon(_getIcon(item['type']), color: theme.colorScheme.secondary),
            title: Text(
              item['name'],
              style: TextStyle(color: theme.textTheme.bodyLarge?.color),
            ),
            subtitle: Text(
              item['type'],
              style: TextStyle(color: theme.textTheme.bodySmall?.color),
            ),
            // Inside your ListView.builder's itemBuilder:

            onTap: () {
              // 1. Close the search bar first
              close(context, item);

              // 2. Extract common data
              final int id = item['id'];
              final String name = item['name'];
              final String type = item['type'];

              // 3. Navigate based on the type of result
              if (type == 'League') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => LeagueDetailView(
                      leagueId: id,
                      leagueName: name,
                    ),
                  ),
                );
              } else if (type == 'Team') {
                final viewModel = Provider.of<MatchViewModel>(context, listen: false);

                // This triggers the filter in your logic
                viewModel.filterByTeam(id);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Showing matches for $name'),
                    backgroundColor: const Color(0xFFD32F2F),
                    duration: const Duration(seconds: 2),
                  ),
                );

                // Returns to Home screen to show the filtered matches
                Navigator.popUntil(context, (route) => route.isFirst);

              } else if (type == 'Player') {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Player stats for $name coming soon!')),
                );
              } else {
                // Default fallback for any other types
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Detail screen coming soon!')),
                );
              }
            },
          );
        },
      ),
    );
  }

  IconData _getIcon(String type) {
    switch (type) {
      case 'League': return Icons.emoji_events_rounded;
      case 'Team': return Icons.shield_rounded;
      case 'Player': return Icons.person_rounded;
      default: return Icons.search;
    }
  }
}
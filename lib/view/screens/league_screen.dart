import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/match_viewmodel.dart';
import 'league_detail_view.dart';

class LeagueScreen extends StatefulWidget {
  const LeagueScreen({super.key});

  @override
  State<LeagueScreen> createState() => _LeagueScreenState();
}

class _LeagueScreenState extends State<LeagueScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MatchViewModel>().fetchLeagues();
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MatchViewModel>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      // SYNC: Background color from theme
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        // Let the global theme handle colors (Navy for Light, Black for Dark)
        title: const Text('All Leagues', style: TextStyle(fontWeight: FontWeight.bold)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              onChanged: viewModel.filterLeagues,
              // SYNC: Text color for dark mode input
              style: TextStyle(color: theme.textTheme.bodyLarge?.color),
              decoration: InputDecoration(
                hintText: 'Search leagues...',
                hintStyle: TextStyle(color: theme.textTheme.bodySmall?.color),
                prefixIcon: Icon(Icons.search, color: isDark ? Colors.white70 : theme.colorScheme.primary),
                filled: true,
                // SYNC: Slightly lighter than background in dark mode, grey[100] in light
                fillColor: isDark ? theme.colorScheme.surface : Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ),
      body: viewModel.isLoading && viewModel.availableLeagues.isEmpty
          ? Center(child: CircularProgressIndicator(color: theme.colorScheme.secondary))
          : ListView.builder(
        itemCount: viewModel.filteredLeagues.length,
        itemBuilder: (context, index) {
          final leagueData = viewModel.filteredLeagues[index];
          final league = leagueData['league'];
          final isFav = viewModel.favoriteLeagueIds.contains(league['id']);

          return ListTile(
            leading: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark ? theme.colorScheme.surface : Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Image.network(
                league['logo'] ?? '',
                width: 40,
                height: 40,
                errorBuilder: (_, __, ___) => Icon(Icons.flag, color: theme.textTheme.bodySmall?.color),
              ),
            ),
            title: Text(
                league['name'],
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: theme.textTheme.bodyLarge?.color,
                )
            ),
            subtitle: Text(
              leagueData['country']['name'] ?? '',
              style: TextStyle(color: theme.textTheme.bodySmall?.color),
            ),
            trailing: IconButton(
              icon: Icon(isFav ? Icons.favorite : Icons.favorite_border),
              // SYNC: Use secondary (Red) for favorites, themed grey for borders
              color: isFav ? theme.colorScheme.secondary : theme.textTheme.bodySmall?.color?.withOpacity(0.5),
              onPressed: () => viewModel.toggleFavorite(league['id']),
            ),
            onTap: () {
              viewModel.updateSelectedLeague(league['id']);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => LeagueDetailView(
                    leagueName: league['name'],
                    leagueId: league['id'],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
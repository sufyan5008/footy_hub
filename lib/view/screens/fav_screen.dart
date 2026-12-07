import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/match_viewmodel.dart';
// Import your detail screen and potentially the model
import 'league_detail_view.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MatchViewModel>();
    final favs = viewModel.favoriteLeagues;

    return Scaffold(
      // Matching your brand theme
      appBar: AppBar(
        title: const Text('MY FAVORITES'),
      ),
      body: favs.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.favorite_border, size: 80, color: Colors.grey[800]),
            const SizedBox(height: 16),
            const Text(
              'No favorite leagues yet',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 10),
        itemCount: favs.length,
        itemBuilder: (context, index) {
          final league = favs[index]['league'];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: ListTile(
              leading: Image.network(
                league['logo'],
                width: 40,
                // Error handling for network images is a must for Play Store
                errorBuilder: (context, error, stackTrace) =>
                const Icon(Icons.sports_soccer),
              ),
              title: Text(
                league['name'],
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(league['country'] ?? 'International'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                // 1. Update the ViewModel so other screens know which league is active
                viewModel.updateSelectedLeague(league['id']);

                // 2. Navigate to the Detail Screen
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => LeagueDetailView(
                      leagueId: league['id'],
                      leagueName: league['name'],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
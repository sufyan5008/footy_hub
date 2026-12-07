import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/match_viewmodel.dart';

class LeagueDetailView extends StatefulWidget {
  final String leagueName;
  final int leagueId;

  const LeagueDetailView({
    super.key,
    required this.leagueName,
    required this.leagueId
  });

  @override
  State<LeagueDetailView> createState() => _LeagueDetailViewState();
}

class _LeagueDetailViewState extends State<LeagueDetailView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MatchViewModel>().fetchLeagueDetails(widget.leagueId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MatchViewModel>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.leagueName, style: const TextStyle(fontWeight: FontWeight.w900)),
          actions: [
            // SEASON SELECTOR
            Container(
              margin: const EdgeInsets.only(right: 12, top: 8, bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: vm.currentViewedSeason,
                  dropdownColor: isDark ? const Color(0xFF1A1F36) : Colors.white,
                  icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 20),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  items: vm.availableSeasons.map((int year) {
                    return DropdownMenuItem<int>(
                      value: year,
                      child: Text('$year'),
                    );
                  }).toList(),
                  onChanged: (int? newValue) {
                    if (newValue != null) {
                      vm.fetchLeagueDetails(widget.leagueId, season: newValue);
                    }
                  },
                ),
              ),
            ),
          ],
          bottom: TabBar(
            indicatorColor: theme.colorScheme.secondary,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white.withOpacity(0.6),
            indicatorWeight: 3,
            tabs: const [Tab(text: "Table"), Tab(text: "Matches"), Tab(text: "Scorers")],
          ),
        ),
        body: vm.isLeagueLoading
            ? Center(child: CircularProgressIndicator(color: theme.colorScheme.secondary))
            : TabBarView(
          children: [
            _buildStandingsTab(vm, theme),
            _buildMatchesTab(vm.fixtures, theme),
            _buildScorersTab(vm.scorers, theme),
          ],
        ),
      ),
    );
  }

  Widget _buildStandingsTab(MatchViewModel vm, ThemeData theme) {
    if (vm.standings.isEmpty) return _buildEmptyState("No standings available.", theme);

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: theme.brightness == Brightness.dark ? Colors.white.withOpacity(0.05) : Colors.grey[200],
          child: Row(
            children: const [
              SizedBox(width: 25, child: Text('#', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
              Expanded(child: Text('TEAM', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
              SizedBox(width: 25, child: Text('P', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
              SizedBox(width: 25, child: Text('GD', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
              SizedBox(width: 30, child: Text('PTS', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
              SizedBox(width: 80, child: Text('FORM', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: vm.standings.length,
            separatorBuilder: (_, __) => Divider(height: 1, color: theme.dividerColor.withOpacity(0.1)),
            itemBuilder: (context, index) {
              final team = vm.standings[index];
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    SizedBox(width: 25, child: Text('${team['rank']}', style: TextStyle(fontSize: 12, color: theme.textTheme.bodyMedium?.color))),
                    Expanded(
                      child: Row(
                        children: [
                          Image.network(team['team']['logo'], width: 20, height: 20),
                          const SizedBox(width: 8),
                          Flexible(child: Text(team['team']['name'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)),
                        ],
                      ),
                    ),
                    SizedBox(width: 25, child: Text('${team['all']['played']}', textAlign: TextAlign.center)),
                    SizedBox(width: 25, child: Text('${team['goalsDiff']}', textAlign: TextAlign.center)),
                    SizedBox(width: 30, child: Text('${team['points']}', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.secondary))),
                    SizedBox(width: 80, child: Center(child: vm.buildFormIcons(team['form']))),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMatchesTab(List<dynamic> fixtures, ThemeData theme) {
    if (fixtures.isEmpty) return _buildEmptyState("No matches found.", theme);

    final sortedFixtures = List.from(fixtures);
    sortedFixtures.sort((a, b) => DateTime.parse(b['fixture']['date']).compareTo(DateTime.parse(a['fixture']['date'])));

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: sortedFixtures.length,
      itemBuilder: (context, index) {
        final fixture = sortedFixtures[index];
        final home = fixture['teams']['home'];
        final away = fixture['teams']['away'];
        final status = fixture['fixture']['status']['short'];
        final isLive = ['1H', '2H', 'HT', 'ET', 'P'].contains(status);

        return Card(
          // Use global card theme
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(child: Text(home['name'], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600), textAlign: TextAlign.end, overflow: TextOverflow.ellipsis)),
                      const SizedBox(width: 8),
                      Image.network(home['logo'], width: 24, height: 24),
                    ],
                  ),
                ),
                Container(
                  width: 70,
                  alignment: Alignment.center,
                  child: Column(
                    children: [
                      Text(
                        status == 'NS'
                            ? fixture['fixture']['date'].toString().substring(11, 16)
                            : "${fixture['goals']['home']} - ${fixture['goals']['away']}",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isLive ? Colors.green : (status == 'NS' ? theme.textTheme.bodyMedium?.color : theme.colorScheme.secondary),
                        ),
                      ),
                      if (isLive) const Text("LIVE", style: TextStyle(fontSize: 8, color: Colors.green, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Image.network(away['logo'], width: 24, height: 24),
                      const SizedBox(width: 8),
                      Flexible(child: Text(away['name'], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildScorersTab(List<dynamic> scorers, ThemeData theme) {
    if (scorers.isEmpty) return _buildEmptyState("No stats available", theme);

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: scorers.length,
      itemBuilder: (context, index) {
        final player = scorers[index]['player'];
        final stats = scorers[index]['statistics'][0];

        return Card(
          child: ListTile(
            leading: CircleAvatar(backgroundImage: NetworkImage(player['photo'] ?? '')),
            title: Text(player['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(stats['team']['name']),
            trailing: Text('${stats['goals']['total']}',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: theme.colorScheme.secondary)),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(String message, ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.sports_soccer, size: 50, color: theme.dividerColor),
          const SizedBox(height: 10),
          Text(message, style: TextStyle(color: theme.textTheme.bodySmall?.color)),
        ],
      ),
    );
  }
}
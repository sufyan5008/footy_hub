import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../../core/services/ad_service.dart';
import '../viewmodels/match_viewmodel.dart';
import '../widgets/match_details_component.dart';
import 'upcoming_matches_screen.dart';

class GamesScreen extends StatefulWidget {
  const GamesScreen({Key? key}) : super(key: key);

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  NativeAd? _nativeAd;
  bool _isAdLoaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MatchViewModel>().initialize();
      _initNativeAd(); // <--- ADD THIS LINE
    });
  }

  void _initNativeAd() {
    if (_nativeAd != null) return;

    // Get brightness to set template background correctly
    final isDark = Theme.of(context).brightness == Brightness.dark;

    _nativeAd = AdService.loadNativeAd(
      isDarkMode: isDark, // <--- PASS THIS
      onAdLoaded: (ad) {
        if (mounted) {
          setState(() {
            _isAdLoaded = true;
          });
        }
      },
    );
  }

  @override
  void dispose() {
    _nativeAd?.dispose(); // CRITICAL: Policy requirement to prevent memory leaks
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // This 'watches' the subscription status. If it changes to true, the UI rebuilds instantly.

    return Consumer<MatchViewModel>(
      builder: (context, viewModel, _) {
        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          body: SafeArea(
            child: Column(
              children: [
                _buildLeagueSelector(viewModel, theme),
                if (!viewModel.isLiveMode) _buildDateSelector(viewModel, theme),
                if (viewModel.isLoading)
                  Expanded(
                    child: Center(
                      child: CircularProgressIndicator(
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                  ),
                if (!viewModel.isLoading && viewModel.fixtures.isNotEmpty)
                  Expanded(
                    child: RefreshIndicator(
                      color: theme.colorScheme.secondary,
                      onRefresh: () => viewModel.fetchFixtures(),
                      child: _buildMatchList(viewModel, theme),
                    ),
                  ),
                if (!viewModel.isLoading && viewModel.fixtures.isEmpty)
                  Expanded(child: _buildEmptyState(viewModel.isLiveMode, theme)),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- MATCH LIST BUILDER ---
  Widget _buildMatchList(MatchViewModel viewModel, ThemeData theme) {
    final liveMatches = viewModel.fixtures.where((match) {
      final status = match['fixture']?['status']?['short'];
      return status != null && ['1H', '2H', 'LIVE'].contains(status);
    }).toList();

    final topFixture = liveMatches.isNotEmpty ? liveMatches.first : viewModel.fixtures.first;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => _showMatchDetails(context, topFixture['fixture']['id'], viewModel, theme),
            child: _buildMainMatchCard(topFixture, theme),
          ),

          // --- ADMOB NATIVE AD (POLICY COMPLIANT) ---
          // 1. Check if ad is loaded. 2. Check if ad object exists. 3. Check if user is NOT premium.
          // --- ADMOB NATIVE AD (POLICY-COMPLIANT & VISUALLY SEPARATED) ---
// 1. Check if ad is loaded. 2. Check if ad object exists.
          if (_isAdLoaded && _nativeAd != null)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              height: 125, // Give it extra height
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.dividerColor.withOpacity(0.2)),
              ),
              padding: const EdgeInsets.all(8),
              child: ClipRRect( // Prevents ad from bleeding over rounded corners
                borderRadius: BorderRadius.circular(8),
                child: AdWidget(ad: _nativeAd!),
              ),
            ),

          _buildUpcomingTitle(context, theme),
          ...viewModel.fixtures
              .where((f) => f['fixture']?['id'] != topFixture['fixture']?['id'])
              .take(8)
              .map(
                (fixture) => GestureDetector(
              onTap: () => _showMatchDetails(context, fixture['fixture']['id'], viewModel, theme),
              child: _buildUpcomingMatchTile(fixture, theme),
            ),
          )
              .toList(),
          _buildSeeAllButton(context, theme),
        ],
      ),
    );
  }

  // --- LEAGUE SELECTOR ---
  Widget _buildLeagueSelector(MatchViewModel viewModel, ThemeData theme) {
    String displayName = "All Leagues (Global)";
    if (viewModel.selectedLeagueId != null) {
      try {
        final selected = viewModel.availableLeagues.firstWhere(
              (l) => l['league']['id'] == viewModel.selectedLeagueId,
        );
        displayName = selected['league']['name'];
      } catch (_) {}
    }

    return GestureDetector(
      onTap: () => _showLeagueSearchSheet(context, viewModel, theme),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.dividerColor.withOpacity(0.1)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(theme.brightness == Brightness.dark ? 0.2 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.search, color: theme.colorScheme.secondary, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                displayName,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.bodyLarge?.color,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
            Icon(
              Icons.arrow_drop_down,
              color: theme.textTheme.bodySmall?.color,
            ),
          ],
        ),
      ),
    );
  }

  void _showLeagueSearchSheet(BuildContext context, MatchViewModel viewModel, ThemeData theme) {
    viewModel.filterLeagues('');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  TextField(
                    style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                    decoration: InputDecoration(
                      hintText: 'Search league...',
                      hintStyle: TextStyle(color: theme.textTheme.bodySmall?.color),
                      prefixIcon: Icon(Icons.search, color: theme.colorScheme.secondary),
                      filled: true,
                      fillColor: theme.brightness == Brightness.dark ? theme.scaffoldBackgroundColor : Colors.grey[100],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    ),
                    onChanged: (value) {
                      viewModel.filterLeagues(value);
                      setSheetState(() {});
                    },
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Consumer<MatchViewModel>(
                      builder: (context, vm, _) {
                        return ListView.builder(
                          itemCount: vm.filteredLeagues.length + 1,
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return ListTile(
                                title: Text(
                                  "All Leagues (Global)",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: theme.textTheme.bodyLarge?.color,
                                  ),
                                ),
                                onTap: () {
                                  vm.updateSelectedLeague(null);
                                  Navigator.pop(context);
                                },
                              );
                            }
                            final league = vm.filteredLeagues[index - 1]['league'];
                            final isSelected = vm.selectedLeagueId == league['id'];
                            return ListTile(
                              leading: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: theme.brightness == Brightness.dark ? theme.scaffoldBackgroundColor : Colors.grey[50],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Image.network(
                                  league['logo'] ?? '',
                                  width: 30,
                                  errorBuilder: (_, __, ___) => Icon(Icons.flag, color: theme.textTheme.bodySmall?.color),
                                ),
                              ),
                              title: Text(
                                league['name'],
                                style: TextStyle(
                                  fontSize: 14,
                                  color: theme.textTheme.bodyLarge?.color,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                              trailing: isSelected ? Icon(Icons.check_circle, color: theme.colorScheme.secondary) : null,
                              onTap: () {
                                vm.updateSelectedLeague(league['id']);
                                Navigator.pop(context);
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDateSelector(MatchViewModel viewModel, ThemeData theme) {
    return Container(
      height: 85,
      padding: const EdgeInsets.only(bottom: 12),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: viewModel.dates.length,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        itemBuilder: (context, index) {
          final date = viewModel.dates[index];
          final isSelected = date.day == viewModel.selectedDate.day &&
              date.month == viewModel.selectedDate.month &&
              date.year == viewModel.selectedDate.year;

          return GestureDetector(
            onTap: () => viewModel.updateSelectedDate(date),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 65,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: isSelected ? theme.colorScheme.secondary : theme.cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? theme.colorScheme.secondary : theme.dividerColor.withOpacity(0.1),
                ),
                boxShadow: isSelected
                    ? [
                  BoxShadow(
                    color: theme.colorScheme.secondary.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ]
                    : [],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateFormat('EEE').format(date).toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      color: isSelected ? Colors.white.withOpacity(0.8) : theme.textTheme.bodySmall?.color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('dd').format(date),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? Colors.white : theme.textTheme.bodyLarge?.color,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMainMatchCard(dynamic fixture, ThemeData theme) {
    final home = fixture['teams']['home'];
    final away = fixture['teams']['away'];
    final goals = fixture['goals'];
    final league = fixture['league'];
    final status = fixture['fixture']['status']['short'];
    final elapsed = fixture['fixture']['status']['elapsed'];
    final date = DateTime.parse(fixture['fixture']['date']);
    final isLive = ['1H', '2H', 'LIVE'].contains(status);
    final isFinished = status == 'FT';

    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: theme.dividerColor.withOpacity(0.1)),
      ),
      color: theme.cardColor,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [
              theme.cardColor,
              theme.brightness == Brightness.dark ? Colors.white.withOpacity(0.02) : theme.colorScheme.primary.withOpacity(0.02)
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '${league['name']} • ${league['round'] ?? ''}'.toUpperCase(),
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                      letterSpacing: 0.5,
                      color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isLive) _buildLivePill(elapsed, theme),
                if (isFinished) _buildFinishedPill(theme),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(child: _buildTeamColumn(home, theme)),
                _buildCenterScore(isLive, isFinished, goals, date, theme),
                Expanded(child: _buildTeamColumn(away, theme)),
              ],
            ),
            Divider(height: 32, thickness: 0.5, color: theme.dividerColor.withOpacity(0.2)),
            if (fixture['fixture']['venue'] != null) _buildVenueInfo(fixture, theme),
          ],
        ),
      ),
    );
  }

  void _showMatchDetails(BuildContext context, int fixtureId, MatchViewModel viewModel, ThemeData theme) {
    // Call the ad first
    AdService.showInterstitial(
      onNext: () async {
        // Everything inside here happens AFTER the ad is closed or if no ad is shown

        // 1. Show your loading sheet
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => _buildMatchDetailsSheet(context, viewModel, theme),
        );

        // 2. Fetch details
        await viewModel.fetchMatchDetails(fixtureId);

        if (!mounted) return;
        Navigator.pop(context); // Remove loading sheet

        // 3. Show actual match details
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => _buildMatchDetailsSheet(context, viewModel, theme),
        );
      },
    );
  }

  Widget _buildMatchDetailsSheet(BuildContext context, MatchViewModel viewModel, ThemeData theme) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(16),
      child: viewModel.selectedMatchDetails == null
          ? Center(
        child: CircularProgressIndicator(
          color: theme.colorScheme.secondary,
        ),
      )
          : MatchDetailsComponent.buildContent(viewModel.selectedMatchDetails!),
    );
  }

  Widget _buildLivePill(dynamic elapsed, ThemeData theme) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: theme.colorScheme.secondary,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.circle, color: Colors.white, size: 6),
        const SizedBox(width: 6),
        Text(
          '${elapsed ?? ''}\'',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );

  Widget _buildFinishedPill(ThemeData theme) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: theme.dividerColor.withOpacity(0.1),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      'FT',
      style: TextStyle(
        color: theme.textTheme.bodyLarge?.color,
        fontSize: 11,
        fontWeight: FontWeight.w900,
      ),
    ),
  );

  Widget _buildCenterScore(bool isLive, bool isFinished, dynamic goals, DateTime date, ThemeData theme) {
    return Column(
      children: [
        if (isLive || isFinished)
          Text(
            '${goals['home'] ?? '0'} - ${goals['away'] ?? '0'}',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
        if (!isLive && !isFinished)
          Text(
            DateFormat('HH:mm').format(date),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
        Text(
          "VS",
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: theme.colorScheme.secondary,
          ),
        ),
      ],
    );
  }

  Widget _buildTeamColumn(Map<String, dynamic> team, ThemeData theme) => Column(
    children: [
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: theme.brightness == Brightness.dark ? theme.scaffoldBackgroundColor : Colors.grey[50],
          shape: BoxShape.circle,
        ),
        child: Image.network(
          team['logo'] ?? '',
          height: 55,
          width: 55,
          errorBuilder: (_, __, ___) => Icon(
            Icons.sports_soccer,
            size: 40,
            color: theme.textTheme.bodySmall?.color?.withOpacity(0.2),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Text(
        team['name'] ?? '',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: theme.textTheme.bodyLarge?.color,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    ],
  );

  Widget _buildUpcomingMatchTile(dynamic fixture, ThemeData theme) {
    final home = fixture['teams']['home'];
    final away = fixture['teams']['away'];
    final date = DateTime.parse(fixture['fixture']['date']);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withOpacity(0.1)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Image.network(home['logo'], width: 35),
        title: Row(
          children: [
            Expanded(
              child: Text(
                home['name'],
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: theme.textTheme.bodyLarge?.color,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: Text(
                "vs",
                style: TextStyle(
                  color: theme.colorScheme.secondary,
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                ),
              ),
            ),
            Expanded(
              child: Text(
                away['name'],
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: theme.textTheme.bodyLarge?.color,
                ),
              ),
            ),
          ],
        ),
        trailing: Image.network(away['logo'], width: 35),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Center(
            child: Text(
              DateFormat('HH:mm').format(date),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: theme.textTheme.bodySmall?.color?.withOpacity(0.5),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUpcomingTitle(BuildContext context, ThemeData theme) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
    child: Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: theme.colorScheme.secondary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'UPCOMING MATCHES',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 14,
            letterSpacing: 1,
            color: theme.textTheme.bodyLarge?.color,
          ),
        ),
      ],
    ),
  );

  Widget _buildSeeAllButton(BuildContext context, ThemeData theme) => Padding(
    padding: const EdgeInsets.all(20),
    child: SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => UpcomingMatchesScreen(
              selectedDate: context.read<MatchViewModel>().selectedDate,
            ),
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: theme.dividerColor.withOpacity(0.2)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          foregroundColor: theme.textTheme.bodyLarge?.color,
        ),
        child: const Text(
          'VIEW FULL SCHEDULE',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1),
        ),
      ),
    ),
  );

  Widget _buildEmptyState(bool isLiveMode, ThemeData theme) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          isLiveMode ? Icons.live_tv_rounded : Icons.sports_soccer_rounded,
          size: 64,
          color: theme.textTheme.bodySmall?.color?.withOpacity(0.1),
        ),
        const SizedBox(height: 16),
        Text(
          isLiveMode ? 'No active matches at the moment' : 'No matches found for this date',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: theme.textTheme.bodySmall?.color?.withOpacity(0.5),
          ),
        ),
      ],
    ),
  );

  Widget _buildVenueInfo(dynamic fixture, ThemeData theme) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(
        Icons.location_on_rounded,
        size: 14,
        color: theme.colorScheme.secondary,
      ),
      const SizedBox(width: 6),
      Text(
        fixture['fixture']['venue']['name'] ?? '',
        style: TextStyle(
          color: theme.textTheme.bodySmall?.color?.withOpacity(0.5),
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    ],
  );
}

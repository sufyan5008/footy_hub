// lib/view/screens/live_matches_screen.dart
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';
import '../../core/services/ad_service.dart';
import '../viewmodels/match_viewmodel.dart';
import '../widgets/match_details_component.dart';

class LiveMatchesScreen extends StatefulWidget {
  const LiveMatchesScreen({super.key});

  @override
  State<LiveMatchesScreen> createState() => _LiveMatchesScreenState();
}

class _LiveMatchesScreenState extends State<LiveMatchesScreen> {
  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;

  @override
  void initState() {
    super.initState();
    _initBannerAd(); // Start loading the banner immediately

    // Start the timer and fetch data when entering this screen
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final vm = context.read<MatchViewModel>();
      if (!vm.isLiveMode) vm.toggleLiveMode();
    });
  }

  void _initBannerAd() {
    _bannerAd = AdService.loadBannerAd(
      onAdLoaded: (ad) {
        // ONLY call setState if the user is still on this screen
        if (mounted) {
          setState(() {
            _isBannerLoaded = true;
          });
        }
      },
    );
  }

  @override
  void dispose() {
    _bannerAd?.dispose(); // CRITICAL: Free up memory when leaving screen
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<MatchViewModel>(
      builder: (context, viewModel, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Live Matches'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                viewModel.toggleLiveMode(); // Stop the timer
                Navigator.pop(context);
              },
            ),
          ),
          body: _buildBody(viewModel),
          // --- BANNER DISPLAY AREA ---
          /*bottomNavigationBar:
              _isBannerLoaded && _bannerAd != null
                  ? Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    // Adds a clean safety gap
                    alignment: Alignment.center,
                    width: _bannerAd!.size.width.toDouble(),
                    height: _bannerAd!.size.height.toDouble(),
                    // Add a small background color to separate from content
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: AdWidget(ad: _bannerAd!),
                  )
                  : const SizedBox.shrink(),*/
          bottomNavigationBar: _isBannerLoaded && _bannerAd != null
              ? SafeArea( // Use SafeArea to protect home indicator on iOS/Android
            child: Container(
              height: _bannerAd!.size.height.toDouble(),
              width: double.infinity, // Let it fill the screen width
              color: Theme.of(context).scaffoldBackgroundColor,
              child: AdWidget(ad: _bannerAd!),
            ),
          )
              : const SizedBox.shrink(),
        );
      },
    );
  }

  Widget _buildBody(MatchViewModel viewModel) {
    if (viewModel.isLoading && viewModel.liveFixtures.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.liveFixtures.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.live_tv, size: 60, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              viewModel.selectedLeagueId != null
                  ? 'No live matches in this league'
                  : 'No live matches currently',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('Matches will appear here when they start'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: viewModel.fetchLiveMatches,
              child: const Text('Refresh Now'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => viewModel.fetchLiveMatches(),
      child: ListView.builder(
        // Add 60-70 pixels of padding at the bottom so the last match
        // isn't hidden by the banner ad.
        padding: const EdgeInsets.only(top: 8, left: 8, right: 8, bottom: 70),
        itemCount: viewModel.liveFixtures.length,
        itemBuilder: (context, index) {
          final match = viewModel.liveFixtures[index];
          return _buildLiveMatchCard(match);
        },
      ),
    );
  }

  // Your existing _buildLiveMatchCard method remains here...
  Widget _buildLiveMatchCard(dynamic fixture) {
    final home = fixture['teams']['home'];
    final away = fixture['teams']['away'];
    final goals = fixture['goals'];
    final status = fixture['fixture']['status'];
    final elapsed = status['elapsed'];
    final league = fixture['league'];

    return GestureDetector(
      onTap: () => _openDetails(fixture['fixture']['id']),
      child: Card(
        margin: const EdgeInsets.all(8),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      league['name'],
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.circle, color: Colors.white, size: 8),
                        const SizedBox(width: 4),
                        Text(
                          'LIVE ${elapsed ?? ''}\'',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _buildTeamCol(home)),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '${goals['home'] ?? '0'} - ${goals['away'] ?? '0'}',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '$elapsed\'',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                  Expanded(child: _buildTeamCol(away)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTeamCol(dynamic team) {
    return Column(
      children: [
        Image.network(
          team['logo'],
          height: 40,
          width: 40,
          errorBuilder: (_, __, ___) => const Icon(Icons.sports_soccer),
        ),
        const SizedBox(height: 8),
        Text(
          team['name'],
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  void _openDetails(int id) async {
    final vm = context.read<MatchViewModel>();

    // POLICY COMPLIANT: Trigger the ad on the transition to details.
    // The AdService will check if the cooldown (gap) has passed before showing.
    AdService.showInterstitial(
      onNext: () async {
        // This block runs after the ad is closed OR if the ad is skipped due to cooldown

        if (!mounted) return;

        // 1. Show loading sheet
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder:
              (context) => const SizedBox(
                height: 200,
                child: Center(child: CircularProgressIndicator()),
              ),
        );

        // 2. Fetch data
        await vm.fetchMatchDetails(id);

        if (!mounted) return;
        Navigator.pop(context); // close loader

        // 3. Show details sheet
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder:
              (context) => Consumer<MatchViewModel>(
                builder: (context, viewModel, _) {
                  return Container(
                    height: MediaQuery.of(context).size.height * 0.85,
                    padding: const EdgeInsets.all(16),
                    child:
                        viewModel.selectedMatchDetails == null
                            ? const Center(child: CircularProgressIndicator())
                            : MatchDetailsComponent.buildContent(
                              viewModel.selectedMatchDetails!,
                            ),
                  );
                },
              ),
        );
      },
    );
  }
}

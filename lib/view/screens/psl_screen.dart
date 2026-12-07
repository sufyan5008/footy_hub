import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/services/ad_service.dart';
import '../viewmodels/psl_view_model.dart';

class PSLScreen extends StatefulWidget {
  const PSLScreen({super.key});

  @override
  State<PSLScreen> createState() => _PSLScreenState();
}

class _PSLScreenState extends State<PSLScreen> {
  NativeAd? _nativeAd;
  bool _isNativeAdLoaded = false;
  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        _initAds();
        context.read<PSLViewModel>().initialize();
      }
    });
  }

  void _initAds() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Banner Ad
    _bannerAd = AdService.loadBannerAd(
      onAdLoaded: (ad) {
        if (mounted) {
          setState(() {
            // We assign it here ONLY when we are sure it loaded
            _bannerAd = ad as BannerAd;
            _isBannerLoaded = true;
          });
        } else {
          ad.dispose(); // Screen is gone? Kill the ad immediately.
        }
      },
    );

    // Native Ad
    _nativeAd = AdService.loadNativeAd(
      isDarkMode: isDark,
      onAdLoaded: (ad) {
        if (mounted) {
          setState(() {
            _nativeAd = ad as NativeAd; // Assign the loaded ad here
            _isNativeAdLoaded = true;
          });
        } else {
          ad.dispose();
        }
      },
      onAdFailedToLoad: (ad, error) {
        ad.dispose();
        debugPrint("Native Ad Failed to load: $error");
      },
    );
  }

  @override
  void dispose() {
    _nativeAd?.dispose();
    _bannerAd?.dispose();
    super.dispose();
  }

  // 🔹 PROFESSIONAL PLAYER DETAILS SHEET
  void _showPlayerProfile(dynamic scorer) {
    AdService.showInterstitial(onNext: () {
      final player = scorer['player'];
      final stats = scorer['statistics'][0];

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => Container(
          height: MediaQuery.of(context).size.height * 0.6,
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 20),
              CircleAvatar(radius: 60, backgroundImage: NetworkImage(player['photo'])),
              const SizedBox(height: 10),
              Text(player['name'], style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              Text(stats['team']['name'], style: const TextStyle(color: Colors.grey)),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _statItem("Goals", stats['goals']['total'].toString()),
                  _statItem("Assists", (stats['goals']['assists'] ?? 0).toString()),
                  _statItem("Rating", stats['games']['rating']?.substring(0, 3) ?? "0.0"),
                ],
              ),
              const Spacer(),
            ],
          ),
        ),
      );
    });
  }

  Widget _statItem(String label, String value) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
        Text(label, style: const TextStyle(color: Colors.grey)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final viewModel = Provider.of<PSLViewModel>(context);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => viewModel.refreshData(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
            // 1. Quick Stats Grid
            SliverToBoxAdapter(child: _buildQuickStats(viewModel, theme)),

            // 2. Top Performers (Clickable with Ad)
            SliverToBoxAdapter(
              child: _buildSectionHeader("Top Scorers", theme),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 160,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: viewModel.topScorers.length,
                  itemBuilder: (context, index) => GestureDetector(
                    onTap: () => _showPlayerProfile(viewModel.topScorers[index]),
                    child: _buildPerformerCard(viewModel.topScorers[index], theme),
                  ),
                ),
              ),
            ),

            // 4. Native Ad Integration
            if (_isNativeAdLoaded)
              SliverToBoxAdapter(child: _buildNativeAdWidget(theme)),

            // 5. Football News Section
            // 5. Football News Section
            SliverToBoxAdapter(child: _buildSectionHeader("Latest Football News", theme)),

// If news is empty and loading, show a spinner, else show the list
            viewModel.isLoading && viewModel.latestNews.isEmpty
                ? const SliverToBoxAdapter(
              child: Center(child: CircularProgressIndicator()),
            )
                : SliverList(
              delegate: SliverChildBuilderDelegate(
                    (context, index) {
                  final article = viewModel.latestNews[index];
                  return _buildNewsCard(article, theme);
                },
                childCount: viewModel.latestNews.length,
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
      bottomNavigationBar: _isBannerLoaded ? _buildBannerAd() : null,
    );
  }

  // 1. Add this function to your _PSLScreenState class
  void _openNewsDetail(dynamic article) {
    final url = article['url'];
    if (url == null || url.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(article['title'] ?? 'News Detail',
                style: const TextStyle(fontSize: 16)),
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          ),
          body: WebViewWidget(
            controller: WebViewController()
              ..setJavaScriptMode(JavaScriptMode.unrestricted)
              ..loadRequest(Uri.parse(url)),
          ),
        ),
      ),
    );
  }

// 2. Updated Professional News Card
  Widget _buildNewsCard(dynamic article, ThemeData theme) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openNewsDetail(article),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Header with Source Badge
            Stack(
              children: [
                if (article['urlToImage'] != null)
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    child: Image.network(
                      article['urlToImage'],
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => Container(
                          height: 150,
                          color: Colors.grey[200],
                          child: const Icon(Icons.broken_image, color: Colors.grey)
                      ),
                    ),
                  ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      "LATEST",
                      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.access_time, size: 14, color: theme.colorScheme.secondary),
                      const SizedBox(width: 4),
                      Text(
                        _formatDate(article['publishedAt']),
                        style: TextStyle(fontSize: 11, color: theme.colorScheme.secondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    article['title'] ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, height: 1.2),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    article['description']?.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), '') ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: theme.textTheme.bodySmall?.color?.withOpacity(0.7)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

// Helper to format date
  String _formatDate(String? dateStr) {
    if (dateStr == null) return "Just now";
    try {
      final DateTime date = DateTime.parse(dateStr);
      return DateFormat('MMM dd, yyyy • hh:mm a').format(date);
    } catch (e) {
      return "Recently";
    }
  }

  Widget _buildNativeAdWidget(ThemeData theme) {
    return Container(
      margin: const EdgeInsets.all(16),
      height: 120,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(15),
      ),
      child: AdWidget(ad: _nativeAd!),
    );
  }

  Widget _buildBannerAd() {
    return SafeArea(
      child: SizedBox( // Use SizedBox for fixed layout
        height: _bannerAd!.size.height.toDouble(),
        width: double.infinity,
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }

  Widget _buildSectionHeader(String title, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    );
  }
}

  Widget _buildQuickStats(PSLViewModel viewModel, ThemeData theme) {
    final stats = viewModel.quickStats;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.6,
        children: [
          _buildStatCard(
            'Matches Today',
            stats['matchesToday']?.toString() ?? '0',
            Icons.event_note,
            Colors.blue,
            theme,
          ),
          _buildStatCard(
            'Live Now',
            stats['liveMatches']?.toString() ?? '0',
            Icons.live_tv,
            theme.colorScheme.secondary,
            theme,
          ),
          _buildStatCard(
            'Goals',
            stats['goalsToday']?.toString() ?? '0',
            Icons.sports_soccer,
            Colors.green,
            theme,
          ),
          _buildStatCard(
            'Top Scorer',
            stats['topScorer'] ?? 'N/A',
            Icons.star,
            Colors.orange,
            theme,
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color iconColor,
    ThemeData theme,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withOpacity(0.05)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: iconColor, size: 20),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: theme.textTheme.bodyLarge?.color,
              ),
            ),
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                color: theme.textTheme.bodySmall?.color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformerCard(dynamic scorer, ThemeData theme) {
    final player = scorer['player'] ?? {};
    final stats = (scorer['statistics'] as List?)?.first ?? {};

    return Container(
      width: 130,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor.withOpacity(0.05)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 25,
            backgroundImage: NetworkImage(player['photo'] ?? ''),
            backgroundColor:
                theme.brightness == Brightness.dark
                    ? theme.scaffoldBackgroundColor
                    : Colors.blue[50],
          ),
          const SizedBox(height: 8),
          Text(
            player['name'] ?? 'Player',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: theme.textTheme.bodyLarge?.color,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            '${stats['goals']?['total'] ?? 0} Goals',
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.secondary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

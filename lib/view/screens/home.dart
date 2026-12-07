import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../main.dart';
import '../viewmodels/navigation_viewmodel.dart';
import '../viewmodels/match_viewmodel.dart';
import '../widgets/app_search_delegate.dart';
import '../widgets/globle_app_bar.dart';
import 'fav_screen.dart';
import 'games_screen.dart';
import 'league_screen.dart';
import 'live_matches_screen.dart';
import 'psl_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  HomeScreen({super.key});

  final List<Widget> screens = [
    const GamesScreen(),
    const PSLScreen(),
    const FavoritesScreen(),
    const LeagueScreen(),
  ];

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void _toggleLiveMatches(BuildContext context) {
    final matchViewModel = Provider.of<MatchViewModel>(context, listen: false);
    matchViewModel.toggleLiveMode();

    if (matchViewModel.isLiveMode) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const LiveMatchesScreen()),
      ).then((_) {
        if (matchViewModel.isLiveMode) {
          matchViewModel.toggleLiveMode();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final nav = Provider.of<NavigationViewModel>(context);
    final matchViewModel = Provider.of<MatchViewModel>(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Inside your Home Screen build method:
    final viewModel = context.watch<MatchViewModel>();

    if (viewModel.selectedTeamId != null || viewModel.selectedLeagueId != null) {
      Padding(
        padding: const EdgeInsets.all(8.0),
        child: ActionChip(
          backgroundColor: const Color(0xFFD32F2F),
          avatar: const Icon(Icons.close, color: Colors.white, size: 16),
          label: Text(
            "Clear Filters",
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          onPressed: () => viewModel.clearFilters(),
        ),
      );
    };
    // SYNC: Status bar icons now adapt (White on Navy in Light, White on Black in Dark)
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.light,
      child: Scaffold(
        key: _scaffoldKey,
        // SYNC: Scaffold background
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: GlobalAppBar(
          isLiveMode: matchViewModel.isLiveMode,
          onLivePressed: () => _toggleLiveMatches(context),
          onSearchPressed: () => _showSearchScreen(context),
          onSettingsPressed: () => _showSettingsScreen(context, theme),
          onMenuPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        drawer: _buildDrawer(context, theme),
        body: IndexedStack(
          index: nav.currentIndex,
          children: screens,
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: nav.currentIndex,
          onTap: nav.updateIndex,
          type: BottomNavigationBarType.fixed,
          // SYNC: Use theme card color or surface for the bar
          backgroundColor: theme.cardColor,
          selectedItemColor: theme.colorScheme.secondary,
          // SYNC: Subtle grey for unselected that works on both themes
          unselectedItemColor: isDark ? Colors.white38 : Colors.grey.shade400,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontSize: 12),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.sports_soccer_rounded), label: 'Games'),
            BottomNavigationBarItem(icon: Icon(Icons.bolt_rounded), label: 'Updates'),
            BottomNavigationBarItem(icon: Icon(Icons.star_rounded), label: 'Favorites'),
            BottomNavigationBarItem(icon: Icon(Icons.emoji_events_rounded), label: 'Leagues'),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context, ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;

    return Drawer(
      backgroundColor: theme.scaffoldBackgroundColor,
      child: Column(
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0D0D0D) : theme.colorScheme.primary,
              image: DecorationImage(
                image: const NetworkImage('https://images.unsplash.com/photo-1574629810360-7efbbe195018?q=80&w=500'),
                fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(
                    (isDark ? Colors.black : theme.colorScheme.primary).withOpacity(0.8),
                    BlendMode.srcOver
                ),
              ),
            ),
            child: const Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                'FOOTBALL\nUPDATES',
                style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 1.2),
              ),
            ),
          ),
          ListTile(
            leading: Icon(Icons.home_rounded, color: isDark ? Colors.white : theme.colorScheme.primary),
            title: Text('Home Dashboard', style: TextStyle(color: theme.textTheme.bodyLarge?.color)),
            onTap: () => Navigator.pop(context),
          ),

          ListTile(
            leading: Icon(Icons.live_tv_rounded, color: theme.colorScheme.secondary),
            title: Text('Live Center', style: TextStyle(color: theme.textTheme.bodyLarge?.color)),
            onTap: () {
              Navigator.pop(context);
              _toggleLiveMatches(context);
            },
          ),
          const Spacer(),
          Divider(color: theme.dividerColor.withOpacity(0.1)),
          ListTile(
            leading: Icon(Icons.settings_outlined, color: theme.textTheme.bodySmall?.color),
            title: Text('Settings', style: TextStyle(color: theme.textTheme.bodyLarge?.color)),
            onTap: () {
              Navigator.pop(context);
              _showSettingsScreen(context, theme);
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  void _showSettingsScreen(BuildContext context, ThemeData theme) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsScreen()));
  }

  // Inside HomeScreen or where GlobalAppBar is used
  void _showSearchScreen(BuildContext context) {
    final viewModel = Provider.of<MatchViewModel>(context, listen: false);

    showSearch(
      context: context,
      delegate: AppSearchDelegate(searchItems: viewModel.allSearchableItems),
    );
  }
}
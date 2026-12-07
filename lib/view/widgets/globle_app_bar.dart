import 'package:flutter/material.dart';

class GlobalAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool isLiveMode;
  final VoidCallback onLivePressed;
  final VoidCallback onSearchPressed;
  final VoidCallback onSettingsPressed;
  final VoidCallback onMenuPressed;

  const GlobalAppBar({
    super.key,
    required this.isLiveMode,
    required this.onLivePressed,
    required this.onSearchPressed,
    required this.onSettingsPressed,
    required this.onMenuPressed,
  });

  @override
  Widget build(BuildContext context) {
    // Accessing our theme colors
    final theme = Theme.of(context);
    final iconColor = theme.appBarTheme.foregroundColor ?? Colors.white;
    return AppBar(
      elevation: 0,
      centerTitle: false,

      leading: IconButton(
        icon: const Icon(Icons.menu_open_rounded), // Modern icon style
        onPressed: onMenuPressed,
        color: iconColor,
      ),

      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FOOTY HUB',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: iconColor,
                letterSpacing: 1.5
            ),
          ),
          Text(
            'LATEST FOOTBALL UPDATES',
            style: TextStyle(
                fontSize: 10,
                color: iconColor.withOpacity(0.7),
                fontWeight: FontWeight.bold
            ),
          ),
        ],
      ),

      actions: [
        // Live Button with Pulse effect logic
        Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: Icon(
                Icons.live_tv_rounded,
                // Red if live, white if not
                color: isLiveMode ? theme.colorScheme.secondary : iconColor,
              ),
              onPressed: onLivePressed,
            ),
            // Small red dot if Live is active
            if (isLiveMode)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondary, // Use themed Red
                    shape: BoxShape.circle,
                      border: Border.all(color: theme.appBarTheme.backgroundColor ?? Colors.black, width: 1.5)
                  ),
                ),
              ),
          ],
        ),
        IconButton(
          icon: const Icon(Icons.search_rounded),
          onPressed: onSearchPressed,
          color: iconColor,
        ),
        IconButton(
          icon: const Icon(Icons.settings_outlined),
          onPressed: onSettingsPressed,
          color: iconColor,
        ),
        const SizedBox(width: 8), // Extra padding at the end
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
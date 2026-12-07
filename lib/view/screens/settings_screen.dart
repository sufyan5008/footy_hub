import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/theme_viewmodel.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _darkMode = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final navy = theme.colorScheme.primary;
    final red = theme.colorScheme.secondary;
    final themeVM = Provider.of<ThemeViewModel>(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('SETTINGS'),
        centerTitle: true,
      ),
      body: ListView(
        children: [
          _buildSectionHeader('PREFERENCES'),
          _buildSettingsTile(
            icon: Icons.notifications_active_outlined,
            title: 'Push Notifications',
            subtitle: 'Get alerts for goals and match starts',
            trailing: Switch.adaptive(
              value: _notificationsEnabled,
              activeColor: red,
              onChanged: (val) => setState(() => _notificationsEnabled = val),
            ),
          ),
          // Update your Switch widget:
          _buildSettingsTile(
            icon: Icons.dark_mode_outlined,
            title: 'Dark Mode',
            subtitle: 'Easier on the eyes at night',
            trailing: Switch.adaptive(
              value: themeVM.isDarkMode,
              activeColor: red,
              onChanged: (val) => themeVM.toggleTheme(val),
            ),
          ),

          _buildSectionHeader('ACCOUNT & SECURITY'),
          _buildSettingsTile(
            icon: Icons.favorite_border_rounded,
            title: 'Manage Favorite Teams',
            subtitle: 'Personalize your feed',
            onTap: () {},
          ),
          _buildSettingsTile(
            icon: Icons.security_rounded,
            title: 'Privacy Policy',
            subtitle: 'How we handle your data',
            onTap: () => _showPrivacyPolicy(context),
          ),

          _buildSectionHeader('SUPPORT'),
          _buildSettingsTile(
            icon: Icons.help_outline_rounded,
            title: 'Help Center',
            onTap: () {},
          ),
          _buildSettingsTile(
            icon: Icons.info_outline_rounded,
            title: 'App Version',
            subtitle: 'v1.0.0',
            onTap: null, // Non-clickable
          ),

          /*const SizedBox(height: 32),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: OutlinedButton(
              onPressed: () {},
              style: OutlinedButton.styleFrom(
                foregroundColor: red,
                side: BorderSide(color: red.withOpacity(0.5)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'SIGN OUT',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),*/
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.5,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final themeVM = Provider.of<ThemeViewModel>(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        // FIX 2: Use cardColor or surface color so it turns dark grey in dark mode
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        boxShadow:
            themeVM.isDarkMode
                ? []
                : [
                  // Hide shadow in dark mode for cleaner look
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color:
                themeVM.isDarkMode ? Colors.white : theme.colorScheme.primary,
            size: 22,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle:
            subtitle != null
                ? Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                )
                : null,
        trailing:
            trailing ??
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: Colors.grey[400],
            ),
      ),
    );
  }

  void _showPrivacyPolicy(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1A1F36), // Your Navy Theme
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.85, // Opens almost full screen for readability
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, scrollController) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            children: [
              // Handle for dragging
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: [
                    const Text(
                      'Privacy Policy',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Effective date: March 06, 2026',
                      style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
                    ),
                    const SizedBox(height: 20),
                    _policySection("Introduction",
                        "Footy Hub ('we', 'us', or 'our') respects your privacy and is committed to protecting your personal information. This policy explains how we collect and safeguard your data when you use the Footy Hub mobile application. By using the App, you agree to the collection and use of information in accordance with this policy."),

                    _policySection("1. Information We Collect",
                        "A. Information you provide: Support emails, feedback, and favorite team preferences.\n\n"
                            "B. Information collected automatically: Usage data (screens viewed), Device data (model, OS version), and Push Notification tokens (to deliver goal alerts)."),

                    _policySection("2. How We Use Information",
                        "We use data to: Provide live scores, deliver real-time push notifications, personalize your favorite leagues, and monitor app performance/stability."),

                    _policySection("3. Third-Party Services",
                        "Footy Hub relies on third-party APIs (such as Sports Data Providers) and Google Firebase for crash reporting and notifications. We do not sell your personal information to third parties."),

                    _policySection("4. Data Retention & Security",
                        "We retain data only as long as necessary to provide core features. We implement industry-standard technical measures to protect your data, though no digital storage is 100% secure."),

                    _policySection("5. Children's Privacy",
                        "Footy Hub is not intended for children under 13. We do not knowingly collect data from children. If we discover such data, we will delete it immediately."),

                    _policySection("6. Contact Us",
                        "For any privacy concerns, contact us at: hashmiappledev@gmail.com"),

                    const SizedBox(height: 30),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD32F2F), // Electric Red
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('I ACCEPT & UNDERSTAND', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

// Helper widget for clean policy formatting
  Widget _policySection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(color: Colors.white.withOpacity(0.7), height: 1.5, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

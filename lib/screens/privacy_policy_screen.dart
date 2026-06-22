import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:watering_log/theme/app_theme.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.textDark;
    final cardColor = isDark ? AppTheme.cardDark : Colors.white;
    final borderColor = isDark 
        ? Colors.white.withValues(alpha: 0.08) 
        : Colors.black.withValues(alpha: 0.05);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Privacy Policy'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          children: [
            // Header Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: borderColor),
                boxShadow: isDark
                    ? []
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: Row(
                children: [
                  const Text('🛡️', style: TextStyle(fontSize: 40)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your Privacy Matters',
                          style: GoogleFonts.outfit(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '100% Offline & Local-First Application',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            color: textColor.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Policy Section 1: Data Collection
            _buildPolicySection(
              context,
              title: '1. Information We Collect',
              content: 
                  'Watering Log does NOT collect, store, or transmit any personal data, usage data, or sensitive information. '
                  'All data you input (such as plant names, species, rooms, sunlight, humidity levels, and watering logs) is stored directly on your physical device and is never sent to any external server.',
              icon: Icons.person_off_rounded,
              textColor: textColor,
              cardColor: cardColor,
              borderColor: borderColor,
            ),
            const SizedBox(height: 16),

            // Policy Section 2: Local Storage
            _buildPolicySection(
              context,
              title: '2. Storage & Security',
              content: 
                  'Your data is saved locally on your device\'s local database. '
                  'Since we do not upload your data to the cloud, your data is as secure as your device. '
                  'If you delete or uninstall the app, your saved plants and logs will be permanently removed and cannot be recovered.',
              icon: Icons.storage_rounded,
              textColor: textColor,
              cardColor: cardColor,
              borderColor: borderColor,
            ),
            const SizedBox(height: 16),

            // Policy Section 3: Third Party
            _buildPolicySection(
              context,
              title: '3. Third-Party Services',
              content: 
                  'Our app does not contain any third-party ads, analytics platforms, software development kits (SDKs), '
                  'or tracking technologies. We believe in keeping your gardening hobby completely distraction-free and private.',
              icon: Icons.verified_user_rounded,
              textColor: textColor,
              cardColor: cardColor,
              borderColor: borderColor,
            ),
            const SizedBox(height: 16),

            // Policy Section 4: Children
            _buildPolicySection(
              context,
              title: '4. Children\'s Privacy',
              content: 
                  'Since we do not collect any personal information whatsoever, this application complies with COPPA '
                  '(Children\'s Online Privacy Protection Act) and is safe for users of all ages.',
              icon: Icons.child_care_rounded,
              textColor: textColor,
              cardColor: cardColor,
              borderColor: borderColor,
            ),
            const SizedBox(height: 16),

            // Policy Section 5: Changes & Contact
            _buildPolicySection(
              context,
              title: '5. Changes to This Policy',
              content: 
                  'We may update our Privacy Policy from time to time. Any changes will be posted directly within the app update. '
                  'If you have any questions or feedback regarding privacy, please contact us at support@wateringlog.com.',
              icon: Icons.info_outline_rounded,
              textColor: textColor,
              cardColor: cardColor,
              borderColor: borderColor,
            ),
            const SizedBox(height: 32),

            // Footer
            Center(
              child: Text(
                'Last Updated: May 2026',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  color: textColor.withValues(alpha: 0.4),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildPolicySection(
    BuildContext context, {
    required String title,
    required String content,
    required IconData icon,
    required Color textColor,
    required Color cardColor,
    required Color borderColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.lightGreen, size: 20),
              const SizedBox(width: 10),
              Text(
                title,
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            content,
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: textColor.withValues(alpha: 0.7),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

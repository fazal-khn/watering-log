import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:watering_log/models/plant.dart';
import 'package:watering_log/providers/plant_provider.dart';
import 'package:watering_log/providers/theme_provider.dart';
import 'package:watering_log/theme/app_theme.dart';
import 'package:watering_log/widgets/plant_card.dart';
import 'package:watering_log/widgets/stats_card.dart';
import 'package:watering_log/screens/plant_detail_screen.dart';
import 'package:watering_log/screens/add_plant_screen.dart';
import 'package:watering_log/screens/privacy_policy_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _currentIndex = 0;
  late final AnimationController _fabController;

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..forward();
  }

  @override
  void dispose() {
    _fabController.dispose();
    super.dispose();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  void _navigateToAddPlant() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddPlantScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        switchInCurve: Curves.easeInOut,
        switchOutCurve: Curves.easeInOut,
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.03, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
        child: _buildTabContent(),
      ),
      floatingActionButton: ScaleTransition(
        scale: CurvedAnimation(
          parent: _fabController,
          curve: Curves.elasticOut,
        ),
        child: FloatingActionButton.extended(
          onPressed: _navigateToAddPlant,
          backgroundColor: AppTheme.lightGreen,
          icon: const Icon(Icons.add_rounded, color: Colors.white),
          label: Text(
            'Add Plant',
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildGlassBottomNav(),
    );
  }

  Widget _buildTabContent() {
    switch (_currentIndex) {
      case 0:
        return _DashboardTab(
          key: const ValueKey('dashboard'),
          greeting: _greeting(),
          onAddPlant: _navigateToAddPlant,
        );
      case 1:
        return const _CalendarTab(key: ValueKey('calendar'));
      case 2:
        return const _LocationsTab(key: ValueKey('locations'));
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildGlassBottomNav() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: isDark
                ? Colors.black.withValues(alpha: 0.55)
                : Colors.white.withValues(alpha: 0.7),
            border: Border(
              top: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06),
                width: 0.5,
              ),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(
                    icon: Icons.dashboard_rounded,
                    label: 'Dashboard',
                    index: 0,
                    isDark: isDark,
                  ),
                  _buildNavItem(
                    icon: Icons.calendar_month_rounded,
                    label: 'Calendar',
                    index: 1,
                    isDark: isDark,
                  ),
                  _buildNavItem(
                    icon: Icons.location_on_rounded,
                    label: 'Locations',
                    index: 2,
                    isDark: isDark,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required int index,
    required bool isDark,
  }) {
    final isSelected = _currentIndex == index;
    final unselectedColor = isDark
        ? Colors.white.withValues(alpha: 0.5)
        : Colors.black.withValues(alpha: 0.4);
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.lightGreen.withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected
                  ? AppTheme.lightGreen
                  : unselectedColor,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected
                    ? AppTheme.lightGreen
                    : unselectedColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Dashboard Tab
// ─────────────────────────────────────────────────────────────────────────────

class _DashboardTab extends StatelessWidget {
  final String greeting;
  final VoidCallback onAddPlant;

  const _DashboardTab({
    super.key,
    required this.greeting,
    required this.onAddPlant,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<PlantProvider>(
      builder: (context, provider, _) {
        final plants = provider.plants;

        if (plants.isEmpty) {
          return _buildEmptyState(context);
        }

        final needsWater = plants.where((p) => p.needsWatering).toList();
        final healthyCount = plants.where((p) => p.healthScore >= 0.7).length;

        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 120),
            children: [
              _buildGreetingHeader(context),
              const SizedBox(height: 20),
              _buildStatsRow(
                totalPlants: plants.length,
                needsWaterCount: needsWater.length,
                healthyCount: healthyCount,
              ),
              const SizedBox(height: 28),
              if (needsWater.isNotEmpty) ...[
                _buildSectionTitle(context, 'Needs Attention 💧'),
                const SizedBox(height: 12),
                _buildNeedsAttentionList(context, needsWater, provider),
                const SizedBox(height: 28),
              ],
              _buildSectionTitle(context, 'All Plants 🌿'),
              const SizedBox(height: 12),
              ...plants.map(
                (plant) => Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 6,
                  ),
                  child: PlantCard(
                    plant: plant,
                    onTap: () => _navigateToDetail(context, plant),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _navigateToDetail(BuildContext context, Plant plant) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlantDetailScreen(plantId: plant.id),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.textDark;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🪴', style: TextStyle(fontSize: 80)),
          const SizedBox(height: 24),
          Text(
            'No plants yet!',
            style: GoogleFonts.outfit(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add your first plant to start tracking\nyour watering schedule.',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 14,
              color: textColor.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: onAddPlant,
            icon: const Icon(Icons.add_rounded),
            label: Text(
              'Add Your First Plant',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.lightGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGreetingHeader(BuildContext context) {
    final today = DateFormat('EEEE, MMMM d').format(DateTime.now());
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.textDark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: GoogleFonts.outfit(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  today,
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    color: textColor.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              Consumer<ThemeProvider>(
                builder: (context, themeProvider, _) {
                  return IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.05)
                            : Colors.black.withValues(alpha: 0.04),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        themeProvider.isDarkMode
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                        color: themeProvider.isDarkMode
                            ? Colors.amberAccent
                            : AppTheme.primaryGreen,
                        size: 22,
                      ),
                    ),
                    onPressed: () => themeProvider.toggleTheme(),
                  );
                },
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.05)
                        : Colors.black.withValues(alpha: 0.04),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.settings_rounded,
                    color: isDark ? Colors.white : AppTheme.primaryGreen,
                    size: 22,
                  ),
                ),
                onPressed: () => _showSettingsBottomSheet(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showSettingsBottomSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.textDark;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: Container(
              color: isDark
                  ? AppTheme.darkSurface.withValues(alpha: 0.9)
                  : Colors.white.withValues(alpha: 0.9),
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: textColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Text('🪴', style: TextStyle(fontSize: 28)),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Watering Log',
                            style: GoogleFonts.outfit(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: textColor,
                            ),
                          ),
                          Text(
                            'Version 1.0.0',
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              color: textColor.withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Divider(color: textColor.withValues(alpha: 0.1)),
                  const SizedBox(height: 12),
                  
                  // Theme Selector Row (Alternative access)
                  Consumer<ThemeProvider>(
                    builder: (context, themeProvider, _) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.lightGreen.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            themeProvider.isDarkMode
                                ? Icons.dark_mode_rounded
                                : Icons.light_mode_rounded,
                            color: AppTheme.lightGreen,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          'Dark Mode',
                          style: GoogleFonts.outfit(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: textColor,
                          ),
                        ),
                        trailing: Switch.adaptive(
                          value: themeProvider.isDarkMode,
                          onChanged: (_) => themeProvider.toggleTheme(),
                          activeThumbColor: AppTheme.lightGreen,
                          activeTrackColor: AppTheme.lightGreen.withValues(alpha: 0.5),
                        ),
                      );
                    },
                  ),
                  
                  // Privacy Policy Screen Link
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.lightGreen.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.shield_rounded,
                        color: AppTheme.lightGreen,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      'Privacy Policy',
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: textColor,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: textColor.withValues(alpha: 0.4),
                    ),
                    onTap: () {
                      Navigator.pop(context); // Close bottom sheet
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
                      );
                    },
                  ),
                  
                  // Clear All Data
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.delete_sweep_rounded,
                        color: Colors.red,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      'Reset & Clear All Data',
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: Colors.red,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.red.withValues(alpha: 0.4),
                    ),
                    onTap: () {
                      Navigator.pop(context); // Close bottom sheet
                      _showResetConfirmationDialog(context);
                    },
                  ),

                  const SizedBox(height: 24),
                  Divider(color: textColor.withValues(alpha: 0.1)),
                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      'Made with 💚 for plant lovers',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: textColor.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showResetConfirmationDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Clear all plants?',
            style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
          ),
          content: Text(
            'This action is permanent and will delete all your added plants, schedule details, and watering history from your device storage.',
            style: GoogleFonts.outfit(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Cancel',
                style: GoogleFonts.outfit(color: AppTheme.lightGreen, fontWeight: FontWeight.w600),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Provider.of<PlantProvider>(context, listen: false).clearAllPlants();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('All data has been cleared.', style: GoogleFonts.outfit()),
                    backgroundColor: Colors.redAccent,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(
                'Delete Everything',
                style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatsRow({
    required int totalPlants,
    required int needsWaterCount,
    required int healthyCount,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: StatsCard(
              title: 'Total Plants',
              value: '$totalPlants',
              icon: Icons.eco_rounded,
              iconColor: AppTheme.lightGreen,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StatsCard(
              title: 'Needs Water',
              value: '$needsWaterCount',
              icon: Icons.water_drop_rounded,
              iconColor: Colors.orangeAccent,
              subtitle: needsWaterCount > 0 ? 'Attention needed' : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StatsCard(
              title: 'Healthy',
              value: '$healthyCount',
              icon: Icons.favorite_rounded,
              iconColor: Colors.greenAccent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.textDark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        title,
        style: GoogleFonts.outfit(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildNeedsAttentionList(
    BuildContext context,
    List<Plant> plants,
    PlantProvider provider,
  ) {
    return SizedBox(
      height: 160,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: plants.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final plant = plants[index];
          return _buildAttentionCard(context, plant, provider);
        },
      ),
    );
  }

  Widget _buildAttentionCard(
    BuildContext context,
    Plant plant,
    PlantProvider provider,
  ) {
    final daysOverdue = plant.daysUntilNextWatering.abs();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.textDark;
    return GestureDetector(
      onTap: () => _navigateToDetail(context, plant),
      child: Container(
        width: 140,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.orange.withValues(alpha: 0.15),
              Colors.red.withValues(alpha: 0.08),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.orange.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              plant.emoji,
              style: const TextStyle(fontSize: 36),
            ),
            const Spacer(),
            Text(
              plant.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
            Text(
              daysOverdue > 0
                  ? '$daysOverdue day${daysOverdue == 1 ? '' : 's'} overdue'
                  : 'Water today',
              style: GoogleFonts.outfit(
                fontSize: 11,
                color: Colors.orangeAccent,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 30,
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => provider.waterPlant(plant.id),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.lightGreen,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.water_drop_rounded, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      'Water',
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Calendar Tab
// ─────────────────────────────────────────────────────────────────────────────

class _CalendarTab extends StatelessWidget {
  const _CalendarTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PlantProvider>(
      builder: (context, provider, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final textColor = isDark ? Colors.white : AppTheme.textDark;
        final plants = provider.plants;
        final now = DateTime.now();
        final next7Days = List.generate(
          7,
          (i) => DateTime(now.year, now.month, now.day + i),
        );

        // Group plants by next watering date
        final Map<String, List<Plant>> grouped = {};
        for (final day in next7Days) {
          final key = DateFormat('yyyy-MM-dd').format(day);
          grouped[key] = [];
        }
        for (final plant in plants) {
          final nextDate = plant.nextWateringDate;
          final key = DateFormat('yyyy-MM-dd').format(nextDate);
          if (grouped.containsKey(key)) {
            grouped[key]!.add(plant);
          }
        }

        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 120),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Text(
                  'Watering Schedule',
                  style: GoogleFonts.outfit(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Next 7 days',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    color: textColor.withValues(alpha: 0.5),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Weekly strip
              SizedBox(
                height: 100,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: next7Days.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final day = next7Days[index];
                    final key = DateFormat('yyyy-MM-dd').format(day);
                    final dayPlants = grouped[key] ?? [];
                    final isToday = index == 0;

                    return Container(
                      width: 70,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isToday
                            ? AppTheme.lightGreen.withValues(alpha: 0.2)
                            : (isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFEFF3EE)),
                        borderRadius: BorderRadius.circular(16),
                        border: isToday
                            ? Border.all(
                                color: AppTheme.lightGreen.withValues(alpha: 0.4),
                              )
                            : Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.05)
                                    : const Color(0xFFE5E9E4),
                                width: 1,
                              ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            DateFormat('E').format(day),
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: isToday
                                  ? AppTheme.lightGreen
                                  : textColor.withValues(alpha: 0.5),
                            ),
                          ),
                          Text(
                            '${day.day}',
                            style: GoogleFonts.outfit(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: isToday
                                  ? AppTheme.lightGreen
                                  : textColor,
                            ),
                          ),
                          const Spacer(),
                          if (dayPlants.isNotEmpty)
                            Text(
                              dayPlants.map((p) => p.emoji).take(3).join(''),
                              style: const TextStyle(fontSize: 14),
                            ),
                          if (dayPlants.length > 3)
                            Text(
                              '+${dayPlants.length - 3}',
                              style: GoogleFonts.outfit(
                                fontSize: 9,
                                color: textColor.withValues(alpha: 0.5),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 28),

              // Detail list grouped by date
              ...next7Days.map((day) {
                final key = DateFormat('yyyy-MM-dd').format(day);
                final dayPlants = grouped[key] ?? [];
                if (dayPlants.isEmpty) return const SizedBox.shrink();

                final isToday = DateUtils.isSameDay(day, now);
                final label = isToday
                    ? 'Today'
                    : DateFormat('EEEE, MMM d').format(day);

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isToday
                              ? AppTheme.lightGreen
                              : textColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...dayPlants.map(
                        (plant) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.06)
                                : const Color(0xFFEFF3EE),
                            borderRadius: BorderRadius.circular(14),
                            border: isDark
                                ? null
                                : Border.all(
                                    color: const Color(0xFFE5E9E4),
                                    width: 1,
                                  ),
                          ),
                          child: Row(
                            children: [
                              Text(
                                plant.emoji,
                                style: const TextStyle(fontSize: 28),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      plant.name,
                                      style: GoogleFonts.outfit(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: textColor,
                                      ),
                                    ),
                                    Text(
                                      plant.species,
                                      style: GoogleFonts.outfit(
                                        fontSize: 12,
                                        color: textColor.withValues(alpha: 0.5),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.water_drop_rounded,
                                color: AppTheme.lightGreen.withValues(alpha: 0.7),
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Locations Tab
// ─────────────────────────────────────────────────────────────────────────────

class _LocationsTab extends StatefulWidget {
  const _LocationsTab({super.key});

  @override
  State<_LocationsTab> createState() => _LocationsTabState();
}

class _LocationsTabState extends State<_LocationsTab> {
  final Set<String> _expandedLocations = {};

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.textDark;

    return Consumer<PlantProvider>(
      builder: (context, provider, _) {
        final plants = provider.plants;

        // Group by location
        final Map<String, List<Plant>> grouped = {};
        for (final plant in plants) {
          final location = plant.location.isNotEmpty
              ? plant.location
              : 'Unassigned';
          grouped.putIfAbsent(location, () => []).add(plant);
        }

        final locations = grouped.keys.toList()..sort();

        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 120),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Text(
                  'Locations',
                  style: GoogleFonts.outfit(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  '${locations.length} room${locations.length == 1 ? '' : 's'}',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    color: textColor.withValues(alpha: 0.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ...locations.map((location) {
                final locationPlants = grouped[location]!;
                final isExpanded = _expandedLocations.contains(location);

                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 6,
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : const Color(0xFFEFF3EE),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isExpanded
                            ? (isDark
                                ? AppTheme.lightGreen.withValues(alpha: 0.3)
                                : AppTheme.primaryGreen.withValues(alpha: 0.2))
                            : (isDark
                                ? Colors.transparent
                                : const Color(0xFFE5E9E4)),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () {
                            setState(() {
                              if (isExpanded) {
                                _expandedLocations.remove(location);
                              } else {
                                _expandedLocations.add(location);
                              }
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color:
                                        AppTheme.lightGreen.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.location_on_rounded,
                                    color: AppTheme.lightGreen,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        location,
                                        style: GoogleFonts.outfit(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: textColor,
                                        ),
                                      ),
                                      Text(
                                        '${locationPlants.length} plant${locationPlants.length == 1 ? '' : 's'}',
                                        style: GoogleFonts.outfit(
                                          fontSize: 12,
                                          color:
                                              textColor.withValues(alpha: 0.5),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Plant emojis preview
                                Text(
                                  locationPlants
                                      .map((p) => p.emoji)
                                      .take(4)
                                      .join(''),
                                  style: const TextStyle(fontSize: 18),
                                ),
                                const SizedBox(width: 8),
                                AnimatedRotation(
                                  turns: isExpanded ? 0.5 : 0,
                                  duration: const Duration(milliseconds: 300),
                                  child: Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: textColor.withValues(alpha: 0.4),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        AnimatedCrossFade(
                          firstChild: const SizedBox.shrink(),
                          secondChild: Column(
                            children: [
                              Divider(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.08)
                                    : const Color(0xFFE5E9E4),
                                height: 1,
                              ),
                              ...locationPlants.map(
                                (plant) => ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 2,
                                  ),
                                  leading: Text(
                                    plant.emoji,
                                    style: const TextStyle(fontSize: 28),
                                  ),
                                  title: Text(
                                    plant.name,
                                    style: GoogleFonts.outfit(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: textColor,
                                    ),
                                  ),
                                  subtitle: Text(
                                    plant.species,
                                    style: GoogleFonts.outfit(
                                      fontSize: 12,
                                      color: textColor.withValues(alpha: 0.5),
                                    ),
                                  ),
                                  trailing: plant.needsWatering
                                      ? const Icon(
                                          Icons.water_drop_rounded,
                                          color: Colors.orangeAccent,
                                          size: 18,
                                        )
                                      : null,
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => PlantDetailScreen(
                                          plantId: plant.id,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ),
                          crossFadeState: isExpanded
                              ? CrossFadeState.showSecond
                              : CrossFadeState.showFirst,
                          duration: const Duration(milliseconds: 300),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

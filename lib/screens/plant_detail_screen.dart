import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:watering_log/models/plant.dart';
import 'package:watering_log/providers/plant_provider.dart';
import 'package:watering_log/theme/app_theme.dart';
import 'package:watering_log/widgets/health_indicator.dart';
import 'package:watering_log/widgets/watering_button.dart';
import 'package:watering_log/screens/add_plant_screen.dart';

class PlantDetailScreen extends StatelessWidget {
  final String plantId;

  const PlantDetailScreen({super.key, required this.plantId});

  @override
  Widget build(BuildContext context) {
    return Consumer<PlantProvider>(
      builder: (context, provider, _) {
        final plant = provider.getPlantById(plantId);
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final textColor = isDark ? Colors.white : AppTheme.textDark;

        if (plant == null) {
          return Scaffold(
            body: Center(
              child: Text(
                'Plant not found',
                style: GoogleFonts.outfit(
                  color: textColor.withValues(alpha: 0.6),
                  fontSize: 16,
                ),
              ),
            ),
          );
        }

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              _buildSliverAppBar(context, plant, provider),
              SliverToBoxAdapter(
                child: _buildBody(context, plant, provider),
              ),
            ],
          ),
        );
      },
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Sliver AppBar with parallax hero
  // ───────────────────────────────────────────────────────────────────────────

  Widget _buildSliverAppBar(
    BuildContext context,
    Plant plant,
    PlantProvider provider,
  ) {
    return SliverAppBar(
      expandedHeight: 280,
      pinned: true,
      stretch: true,
      backgroundColor: Colors.transparent,
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.3),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.edit_rounded, color: Colors.white, size: 20),
          ),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AddPlantScreen(existingPlant: plant),
              ),
            );
          },
        ),
        IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.delete_rounded, color: Colors.redAccent, size: 20),
          ),
          onPressed: () => _showDeleteDialog(context, plant, provider),
        ),
        const SizedBox(width: 8),
      ],
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [
          StretchMode.zoomBackground,
          StretchMode.fadeTitle,
        ],
        background: _buildHeroHeader(plant),
      ),
    );
  }

  Widget _buildHeroHeader(Plant plant) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Gradient background arc
        ClipPath(
          clipper: _ArcClipper(),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.lightGreen.withValues(alpha: 0.5),
                  AppTheme.lightGreen.withValues(alpha: 0.15),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        // Hero emoji
        Center(
          child: Hero(
            tag: plant.id,
            child: Material(
              color: Colors.transparent,
              child: Text(
                plant.emoji,
                style: const TextStyle(fontSize: 100),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Body
  // ───────────────────────────────────────────────────────────────────────────

  Widget _buildBody(BuildContext context, Plant plant, PlantProvider provider) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.textDark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          // Name & species
          Text(
            plant.name,
            style: GoogleFonts.outfit(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          Text(
            plant.species,
            style: GoogleFonts.outfit(
              fontSize: 15,
              fontStyle: FontStyle.italic,
              color: textColor.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 20),

          // Health indicator
          HealthIndicator(health: plant.healthScore),
          const SizedBox(height: 28),

          // Care schedule
          _buildSectionLabel(context, 'Care Schedule'),
          const SizedBox(height: 12),
          _buildCareScheduleGrid(context, plant.careSchedule),
          const SizedBox(height: 28),

          // Status card
          _buildSectionLabel(context, 'Status'),
          const SizedBox(height: 12),
          _buildStatusCard(context, plant),
          const SizedBox(height: 32),

          // Water button
          Center(
            child: WateringButton(
              onPressed: () => provider.waterPlant(plant.id),
            ),
          ),
          const SizedBox(height: 36),

          // Watering history
          _buildSectionLabel(context, 'Watering History'),
          const SizedBox(height: 16),
          _buildWateringTimeline(context, plant.wateringHistory),
          const SizedBox(height: 60),
        ],
      ),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Care Schedule Grid
  // ───────────────────────────────────────────────────────────────────────────

  Widget _buildCareScheduleGrid(BuildContext context, CareSchedule schedule) {
    final items = <_CareItem>[
      _CareItem(
        icon: Icons.water_drop_rounded,
        color: Colors.blueAccent,
        label: 'Watering',
        value: 'Every ${schedule.wateringIntervalDays} day${schedule.wateringIntervalDays == 1 ? '' : 's'}',
      ),
      _CareItem(
        icon: Icons.wb_sunny_rounded,
        color: Colors.amber,
        label: 'Sunlight',
        value: schedule.sunlight,
      ),
      _CareItem(
        icon: Icons.water_rounded,
        color: Colors.tealAccent,
        label: 'Humidity',
        value: schedule.humidity,
      ),
    ];

    if (schedule.fertilizer != null && schedule.fertilizer!.isNotEmpty) {
      items.add(
        _CareItem(
          icon: Icons.science_rounded,
          color: Colors.greenAccent,
          label: 'Fertilizer',
          value: schedule.fertilizer!,
        ),
      );
    }

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: items.map((item) => _buildCareChip(context, item)).toList(),
    );
  }

  Widget _buildCareChip(BuildContext context, _CareItem item) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.textDark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: item.color.withValues(alpha: isDark ? 0.08 : 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.color.withValues(alpha: isDark ? 0.15 : 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(item.icon, color: item.color, size: 20),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                item.label,
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  color: textColor.withValues(alpha: 0.6),
                ),
              ),
              Text(
                item.value,
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Status Card
  // ───────────────────────────────────────────────────────────────────────────

  Widget _buildStatusCard(BuildContext context, Plant plant) {
    final lastWatered = plant.lastWatered;
    final nextWatering = plant.nextWateringDate;
    final daysUntil = plant.daysUntilNextWatering;
    final isOverdue = daysUntil < 0;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.textDark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? (isDark ? AppTheme.cardDark : Colors.white),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFE5E9E4),
        ),
      ),
      child: Column(
        children: [
          _buildStatusRow(
            context,
            icon: Icons.history_rounded,
            label: 'Last Watered',
            value: lastWatered != null
                ? DateFormat('MMM d, yyyy – h:mm a').format(lastWatered)
                : 'Never',
            color: textColor,
          ),
          Divider(
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : const Color(0xFFE5E9E4),
            height: 24,
          ),
          _buildStatusRow(
            context,
            icon: Icons.schedule_rounded,
            label: 'Next Watering',
            value: DateFormat('MMM d, yyyy').format(nextWatering),
            color: textColor,
          ),
          Divider(
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : const Color(0xFFE5E9E4),
            height: 24,
          ),
          _buildStatusRow(
            context,
            icon: isOverdue
                ? Icons.warning_amber_rounded
                : Icons.timer_outlined,
            label: isOverdue ? 'Overdue' : 'Remaining',
            value: isOverdue
                ? '${daysUntil.abs()} day${daysUntil.abs() == 1 ? '' : 's'} overdue'
                : daysUntil == 0
                    ? 'Today!'
                    : '$daysUntil day${daysUntil == 1 ? '' : 's'} left',
            color: isOverdue ? Colors.redAccent : (isDark ? Colors.greenAccent : AppTheme.primaryGreen),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.textDark;

    return Row(
      children: [
        Icon(icon, color: color.withValues(alpha: 0.7), size: 20),
        const SizedBox(width: 12),
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 13,
            color: textColor.withValues(alpha: 0.5),
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Watering History Timeline
  // ───────────────────────────────────────────────────────────────────────────

  Widget _buildWateringTimeline(BuildContext context, List<WateringEntry> entries) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.textDark;

    if (entries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'No watering records yet.',
            style: GoogleFonts.outfit(
              fontSize: 14,
              color: textColor.withValues(alpha: 0.5),
            ),
          ),
        ),
      );
    }

    // Show most recent first
    final sorted = List<WateringEntry>.from(entries)
      ..sort((a, b) => b.date.compareTo(a.date));

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: sorted.length,
      itemBuilder: (context, index) {
        final entry = sorted[index];
        final isLast = index == sorted.length - 1;
        return _buildTimelineEntry(context, entry, isLast);
      },
    );
  }

  Widget _buildTimelineEntry(BuildContext context, WateringEntry entry, bool isLast) {
    final dateStr = DateFormat('MMM d, yyyy').format(entry.date);
    final timeStr = DateFormat('h:mm a').format(entry.date);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.textDark;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline rail
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: AppTheme.lightGreen,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.lightGreen.withValues(alpha: 0.4),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: AppTheme.lightGreen.withValues(alpha: 0.2),
                    ),
                  ),
              ],
            ),
          ),
          // Content
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : const Color(0xFFEFF3EE),
                borderRadius: BorderRadius.circular(14),
                border: isDark
                    ? null
                    : Border.all(
                        color: const Color(0xFFE5E9E4),
                        width: 1,
                      ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.water_drop_rounded,
                        color: AppTheme.lightGreen,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        dateStr,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        timeStr,
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          color: textColor.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                  if (entry.amountMl != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '💧 ${entry.amountMl} ml',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: textColor.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                  if (entry.notes != null && entry.notes!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      entry.notes!,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: textColor.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Helpers
  // ───────────────────────────────────────────────────────────────────────────

  Widget _buildSectionLabel(BuildContext context, String text) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.textDark;

    return Text(
      text,
      style: GoogleFonts.outfit(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: textColor,
      ),
    );
  }

  void _showDeleteDialog(
    BuildContext context,
    Plant plant,
    PlantProvider provider,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.textDark;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).dialogTheme.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Delete Plant?',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
        content: Text(
          'Are you sure you want to delete "${plant.name}"? This action cannot be undone.',
          style: GoogleFonts.outfit(
            fontSize: 14,
            color: textColor.withValues(alpha: 0.7),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: GoogleFonts.outfit(color: textColor.withValues(alpha: 0.6)),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              provider.deletePlant(plant.id);
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Delete',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Arc Clipper for the gradient header background
// ─────────────────────────────────────────────────────────────────────────────

class _ArcClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path()
      ..lineTo(0, size.height * 0.75)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 1.05,
        size.width,
        size.height * 0.75,
      )
      ..lineTo(size.width, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
// Internal helper data class
// ─────────────────────────────────────────────────────────────────────────────

class _CareItem {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _CareItem({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });
}

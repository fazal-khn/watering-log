import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:watering_log/models/plant.dart';
import 'package:watering_log/providers/plant_provider.dart';
import 'package:watering_log/theme/app_theme.dart';

class AddPlantScreen extends StatefulWidget {
  final Plant? existingPlant;

  const AddPlantScreen({super.key, this.existingPlant});

  bool get isEditing => existingPlant != null;

  @override
  State<AddPlantScreen> createState() => _AddPlantScreenState();
}

class _AddPlantScreenState extends State<AddPlantScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _speciesController;
  late final TextEditingController _locationController;
  late final TextEditingController _fertilizerController;

  static const List<String> _plantEmojis = [
    '🌿', '🌱', '🍃', '🌵', '🌸', '🌺', '🌻', '🌼',
    '🌷', '🪻', '🌹', '🪴', '🎋', '🎍', '🍀', '🪷',
    '🌾', '🍂', '🌴', '🎄', '🌳', '🌲', '🍁', '🥀',
    '🏵️', '🪹', '🌰', '🫘',
  ];

  static const List<String> _locationSuggestions = [
    'Living Room',
    'Bedroom',
    'Kitchen',
    'Bathroom',
    'Balcony',
    'Office',
    'Garden',
  ];

  String _selectedEmoji = '🌿';
  double _wateringInterval = 7;
  String _selectedSunlight = 'medium';
  String _selectedHumidity = 'medium';
  double _fertilizerInterval = 30;

  bool _isSaving = false;
  String? _selectedCategory;
  String? _selectedPresetSpecies;
  bool _isCustomSpecies = true;
  bool _useSmartSuggestion = false;

  bool _isMultiAddMode = false;
  List<_MultiAddPlantEntry> _multiAddEntries = [];

  @override
  void initState() {
    super.initState();

    final plant = widget.existingPlant;
    _nameController = TextEditingController(text: plant?.name ?? '');
    _speciesController = TextEditingController(text: plant?.species ?? '');
    _locationController = TextEditingController(text: plant?.location ?? '');
    _fertilizerController =
        TextEditingController(text: plant?.careSchedule.fertilizer ?? '');

    if (plant != null) {
      _selectedEmoji = plant.emoji;
      _wateringInterval = plant.careSchedule.wateringIntervalDays.toDouble();
      _selectedSunlight = plant.careSchedule.sunlight;
      _selectedHumidity = plant.careSchedule.humidity;
      if (plant.careSchedule.fertilizerIntervalDays != null) {
        _fertilizerInterval =
            plant.careSchedule.fertilizerIntervalDays!.toDouble();
      }

      // Determine category and preset species if possible
      final preset = _findPresetForSpecies(plant.species);
      if (preset != null) {
        for (final entry in _categoryPresets.entries) {
          if (entry.value.contains(preset)) {
            _selectedCategory = entry.key;
            _selectedPresetSpecies = preset.name;
            _isCustomSpecies = false;
            break;
          }
        }
      } else {
        _selectedCategory = 'Custom / Other 🪴';
        _isCustomSpecies = true;
      }
    }

    _multiAddEntries = [
      _MultiAddPlantEntry(
        initialLocation: '',
        initialCategory: 'Foliage Plants 🌿',
      )
    ];

    _locationController.addListener(_onLocationChanged);
    _speciesController.addListener(_onSpeciesChanged);
  }

  @override
  void dispose() {
    _locationController.removeListener(_onLocationChanged);
    _speciesController.removeListener(_onSpeciesChanged);
    _nameController.dispose();
    _speciesController.dispose();
    _locationController.dispose();
    _fertilizerController.dispose();
    for (final entry in _multiAddEntries) {
      entry.dispose();
    }
    super.dispose();
  }

  void _onLocationChanged() {
    _checkAndApplySmartSuggestion();
  }

  void _onSpeciesChanged() {
    _checkAndApplySmartSuggestion();
  }

  void _checkAndApplySmartSuggestion() {
    if (_useSmartSuggestion) {
      final suggested = _calculateSuggestedWateringInterval();
      if (_wateringInterval != suggested.toDouble()) {
        setState(() {
          _wateringInterval = suggested.toDouble();
        });
      }
    }
  }

  void _showSmartSuggestionSnackBar() {
    final suggested = _calculateSuggestedWateringInterval();
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.auto_awesome_rounded, color: AppTheme.lightGreen),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Smart suggestion enabled: every $suggested days based on species, sunlight, humidity, and location!',
                style: GoogleFonts.outfit(),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  bool get _hasFertilizer => _fertilizerController.text.trim().isNotEmpty;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSaving) return;

    if (_isMultiAddMode) {
      await _saveMultiAdd();
      return;
    }

    setState(() => _isSaving = true);

    final careSchedule = CareSchedule(
      wateringIntervalDays: _wateringInterval.round(),
      sunlight: _selectedSunlight,
      humidity: _selectedHumidity,
      fertilizer: _hasFertilizer ? _fertilizerController.text.trim() : null,
      fertilizerIntervalDays:
          _hasFertilizer ? _fertilizerInterval.round() : null,
    );

    final provider = Provider.of<PlantProvider>(context, listen: false);

    try {
      if (widget.isEditing) {
        await provider.updatePlant(
          widget.existingPlant!.copyWith(
            name: _nameController.text.trim(),
            species: _speciesController.text.trim(),
            emoji: _selectedEmoji,
            location: _locationController.text.trim(),
            careSchedule: careSchedule,
          ),
        );
      } else {
        await provider.addPlant(
          name: _nameController.text.trim(),
          species: _speciesController.text.trim(),
          emoji: _selectedEmoji,
          location: _locationController.text.trim(),
          careSchedule: careSchedule,
        );
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save plant: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _saveMultiAdd() async {
    setState(() => _isSaving = true);

    final provider = Provider.of<PlantProvider>(context, listen: false);

    try {
      final List<Plant> plantsToAdd = [];
      for (final entry in _multiAddEntries) {
        final speciesName = entry.isCustomSpecies
            ? entry.speciesController.text.trim()
            : (entry.selectedPresetSpecies ?? 'Houseplant');

        final careSchedule = CareSchedule(
          wateringIntervalDays: entry.wateringIntervalDays,
          sunlight: entry.sunlight,
          humidity: entry.humidity,
          fertilizer: null,
          fertilizerIntervalDays: null,
        );

        final plant = Plant(
          id: const Uuid().v4(),
          name: entry.nameController.text.trim(),
          species: speciesName,
          emoji: entry.emoji,
          location: entry.locationController.text.trim(),
          careSchedule: careSchedule,
          wateringHistory: [],
          dateAdded: DateTime.now(),
        );
        plantsToAdd.add(plant);
      }

      await provider.addMultiplePlants(plantsToAdd);

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save plants: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.textDark;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          widget.isEditing ? 'Edit Plant' : 'Add New Plant',
          style: GoogleFonts.outfit(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: textColor),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildToggleTab(),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: _isMultiAddMode
                      ? _buildMultiAddForm()
                      : _buildSingleAddForm(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToggleTab() {
    if (widget.isEditing) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tabBg = isDark ? AppTheme.cardDark : AppTheme.cardLightElevated;
    final borderCol = isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFE5E9E4);

    return Container(
      margin: const EdgeInsets.only(left: 20, right: 20, top: 12, bottom: 20),
      height: 48,
      decoration: BoxDecoration(
        color: tabBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderCol),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            alignment: _isMultiAddMode ? Alignment.centerRight : Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              child: Container(
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.lightGreen.withValues(alpha: 0.25),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (_isMultiAddMode) {
                      setState(() {
                        _isMultiAddMode = false;
                      });
                    }
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Center(
                    child: Text(
                      'Single Plant',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: !_isMultiAddMode
                            ? Colors.white
                            : (isDark ? Colors.white70 : AppTheme.textDark.withValues(alpha: 0.6)),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (!_isMultiAddMode) {
                      setState(() {
                        _isMultiAddMode = true;
                      });
                    }
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Center(
                    child: Text(
                      'Quick Multi-Add',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _isMultiAddMode
                            ? Colors.white
                            : (isDark ? Colors.white70 : AppTheme.textDark.withValues(alpha: 0.6)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSingleAddForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Emoji Picker ──
        _buildSectionHeader('Choose an Emoji', '🎨'),
        const SizedBox(height: 12),
        _buildEmojiPicker(),
        const SizedBox(height: 28),

        // ── Plant Category ──
        _buildSectionHeader('Plant Category', '🏷️'),
        const SizedBox(height: 12),
        _buildCategoryChips(),
        const SizedBox(height: 28),

        // ── Plant Details ──
        _buildSectionHeader('Plant Details', '🌱'),
        const SizedBox(height: 12),
        _buildNameField(),
        const SizedBox(height: 16),
        _buildSpeciesField(),
        const SizedBox(height: 16),
        _buildLocationField(),
        const SizedBox(height: 8),
        _buildLocationChips(),
        const SizedBox(height: 32),

        // ── Care Schedule ──
        _buildDivider(),
        const SizedBox(height: 20),
        _buildSectionHeader('Care Schedule', '📋'),
        const SizedBox(height: 16),
        _buildWateringIntervalSlider(),
        const SizedBox(height: 24),
        _buildSunlightSelector(),
        const SizedBox(height: 24),
        _buildHumiditySelector(),
        const SizedBox(height: 24),
        _buildFertilizerField(),
        const SizedBox(height: 8),
        _buildFertilizerIntervalSlider(),
        const SizedBox(height: 40),

        // ── Actions ──
        _buildSaveButton(),
        if (widget.isEditing) ...[
          const SizedBox(height: 12),
          _buildCancelButton(),
        ],
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildMultiAddForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _multiAddEntries.length,
          separatorBuilder: (_, idx) => const SizedBox(height: 20),
          itemBuilder: (context, index) {
            return _buildMultiAddCard(index);
          },
        ),
        const SizedBox(height: 24),
        _buildAddAnotherButton(),
        const SizedBox(height: 32),
        _buildDivider(),
        const SizedBox(height: 32),
        _buildMultiAddSaveButton(),
        const SizedBox(height: 32),
      ],
    );
  }

  // ─────────────────────── Section Header ───────────────────────

  Widget _buildSectionHeader(String title, String icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Text(icon, style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : AppTheme.textDark,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor = isDark ? Colors.white.withValues(alpha: 0.15) : const Color(0xFFE5E9E4);
    return Container(
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            dividerColor.withValues(alpha: 0.0),
            dividerColor,
            dividerColor.withValues(alpha: 0.0),
          ],
        ),
      ),
    );
  }

  // ─────────────────────── Emoji Picker ───────────────────────

  Widget _buildEmojiPicker() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fallbackBg = isDark ? AppTheme.cardDark : AppTheme.cardLightElevated;
    final borderCol = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE5E9E4);

    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _plantEmojis.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final emoji = _plantEmojis[index];
          final isSelected = emoji == _selectedEmoji;
          return GestureDetector(
            onTap: () {
              setState(() => _selectedEmoji = emoji);
            },
            child: AnimatedScale(
              scale: isSelected ? 1.15 : 1.0,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutBack,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.lightGreen.withValues(alpha: 0.2)
                      : fallbackBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? AppTheme.lightGreen
                        : borderCol,
                    width: isSelected ? 2.5 : 1,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppTheme.lightGreen.withValues(alpha: 0.3),
                            blurRadius: 12,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  emoji,
                  style: const TextStyle(fontSize: 26),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ─────────────────────── Text Fields ───────────────────────

  Widget _buildNameField() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextFormField(
      controller: _nameController,
      style: GoogleFonts.outfit(color: isDark ? Colors.white : AppTheme.textDark, fontSize: 16),
      decoration: const InputDecoration(
        labelText: 'Plant Name',
        hintText: 'e.g. My Fern',
        prefixIcon: Icon(Icons.local_florist_rounded, color: AppTheme.lightGreen),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter a plant name';
        }
        return null;
      },
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.next,
    );
  }

  Widget _buildCategoryChips() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fallbackBg = isDark ? AppTheme.cardDark : AppTheme.cardLightElevated;
    final borderCol = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE5E9E4);
    final textCol = isDark ? Colors.white.withValues(alpha: 0.8) : AppTheme.textDark.withValues(alpha: 0.8);

    final categories = [
      ..._categoryPresets.keys,
      'Custom / Other 🪴',
    ];

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = category == _selectedCategory;
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedCategory = category;
                if (category == 'Custom / Other 🪴') {
                  _isCustomSpecies = true;
                  _selectedPresetSpecies = null;
                  _speciesController.clear();
                } else {
                  _isCustomSpecies = false;
                  _selectedPresetSpecies = null;
                  _speciesController.clear();
                }
              });
              _checkAndApplySmartSuggestion();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.lightGreen.withValues(alpha: 0.2)
                    : fallbackBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.lightGreen
                      : borderCol,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Center(
                child: Text(
                  category,
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? AppTheme.lightGreen : textCol,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSpeciesField() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fallbackBg = isDark ? AppTheme.cardDark.withValues(alpha: 0.5) : AppTheme.cardLightElevated;
    final borderCol = isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFE5E9E4);

    if (_selectedCategory == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: fallbackBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderCol),
        ),
        child: Row(
          children: [
            Icon(Icons.biotech_rounded, color: isDark ? Colors.white30 : AppTheme.textDark.withValues(alpha: 0.3)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Select a category above to choose a species preset',
                style: GoogleFonts.outfit(
                  color: isDark ? Colors.white.withValues(alpha: 0.4) : AppTheme.textDark.withValues(alpha: 0.4),
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_isCustomSpecies || _selectedCategory == 'Custom / Other 🪴') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: _speciesController,
            style: GoogleFonts.outfit(color: isDark ? Colors.white : AppTheme.textDark, fontSize: 16),
            decoration: InputDecoration(
              labelText: 'Species',
              hintText: 'e.g. Nephrolepis exaltata',
              prefixIcon: const Icon(Icons.biotech_rounded, color: AppTheme.lightGreen),
              suffixIcon: _selectedCategory != 'Custom / Other 🪴'
                  ? IconButton(
                      icon: const Icon(Icons.list_alt_rounded, color: AppTheme.lightGreen),
                      tooltip: 'Choose from presets',
                      onPressed: () {
                        setState(() {
                          _isCustomSpecies = false;
                          _selectedPresetSpecies = null;
                        });
                      },
                    )
                  : null,
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter the species';
              }
              return null;
            },
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
          ),
          if (_selectedCategory != 'Custom / Other 🪴') ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: TextButton.icon(
                onPressed: () {
                  setState(() {
                    _isCustomSpecies = false;
                    _selectedPresetSpecies = null;
                  });
                },
                icon: const Icon(Icons.arrow_back_rounded, size: 16, color: AppTheme.lightGreen),
                label: Text(
                  'Back to species presets',
                  style: GoogleFonts.outfit(
                    color: AppTheme.lightGreen,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
          ],
        ],
      );
    }

    final presets = _categoryPresets[_selectedCategory] ?? [];
    
    return DropdownButtonFormField<String>(
      initialValue: _selectedPresetSpecies,
      dropdownColor: isDark ? AppTheme.cardDarkElevated : Colors.white,
      style: GoogleFonts.outfit(color: isDark ? Colors.white : AppTheme.textDark, fontSize: 16),
      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.lightGreen),
      decoration: const InputDecoration(
        labelText: 'Species Preset',
        prefixIcon: Icon(Icons.biotech_rounded, color: AppTheme.lightGreen),
      ),
      items: [
        ...presets.map((preset) {
          return DropdownMenuItem<String>(
            value: preset.name,
            child: Row(
              children: [
                Text(preset.emoji, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Text(preset.name),
              ],
            ),
          );
        }),
        DropdownMenuItem<String>(
          value: '__custom__',
          child: Row(
            children: [
              Text('✏️', style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Text(
                'Custom Species (Write my own)...',
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
      ],
      onChanged: (value) {
        if (value == '__custom__') {
          setState(() {
            _isCustomSpecies = true;
            _selectedPresetSpecies = null;
            _speciesController.clear();
          });
          _checkAndApplySmartSuggestion();
        } else if (value != null) {
          final preset = presets.firstWhere((p) => p.name == value);
          setState(() {
            _selectedPresetSpecies = value;
            _speciesController.text = preset.name;
            
            // Auto-fill details
            _selectedEmoji = preset.emoji;
            _wateringInterval = preset.wateringIntervalDays.toDouble();
            _selectedSunlight = preset.sunlight;
            _selectedHumidity = preset.humidity;
            
            // Auto-suggest name if empty
            if (_nameController.text.trim().isEmpty) {
              _nameController.text = preset.name;
            }
          });
          _checkAndApplySmartSuggestion();

          // Show a helpful snackbar indicating presets are applied
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Applied presets for ${preset.name}!'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
      validator: (value) {
        if (value == null && !_isCustomSpecies) {
          return 'Please select a species';
        }
        return null;
      },
    );
  }

  Widget _buildLocationField() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextFormField(
      controller: _locationController,
      style: GoogleFonts.outfit(color: isDark ? Colors.white : AppTheme.textDark, fontSize: 16),
      decoration: const InputDecoration(
        labelText: 'Location',
        hintText: 'Where does it live?',
        prefixIcon:
            Icon(Icons.location_on_rounded, color: AppTheme.lightGreen),
      ),
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.next,
    );
  }

  Widget _buildLocationChips() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fallbackBg = isDark ? AppTheme.cardDark : AppTheme.cardLightElevated;
    final borderCol = isDark ? Colors.white.withValues(alpha: 0.1) : const Color(0xFFE5E9E4);
    final textCol = isDark ? Colors.white.withValues(alpha: 0.7) : AppTheme.textDark.withValues(alpha: 0.7);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _locationSuggestions.map((location) {
        final isSelected =
            _locationController.text.trim().toLowerCase() ==
            location.toLowerCase();
        return GestureDetector(
          onTap: () {
            setState(() {
              _locationController.text = location;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppTheme.lightGreen.withValues(alpha: 0.2)
                  : fallbackBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected
                    ? AppTheme.lightGreen
                    : borderCol,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Text(
              location,
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color:
                    isSelected ? AppTheme.lightGreen : textCol,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ─────────────────────── Watering Slider ───────────────────────

  Widget _buildWateringIntervalSlider() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppTheme.cardDark : AppTheme.cardLight;
    final borderCol = isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFE5E9E4);
    final textCol = isDark ? Colors.white : AppTheme.textDark;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderCol),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Title and Interval Display
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '💧 Watering Interval',
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: textCol,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.lightGreen.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Every ${_wateringInterval.round()} day${_wateringInterval.round() == 1 ? '' : 's'}',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.lightGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // Row 2: Smart Suggestion Toggle Switch
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.black.withValues(alpha: 0.02),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFE5E9E4)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppTheme.lightGreen,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Smart Watering Suggestion',
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white.withValues(alpha: 0.9) : AppTheme.textDark.withValues(alpha: 0.9),
                              ),
                            ),
                            Text(
                              'Auto-calculate based on care factors',
                              style: GoogleFonts.outfit(
                                fontSize: 11,
                                color: isDark ? Colors.white.withValues(alpha: 0.45) : AppTheme.textDark.withValues(alpha: 0.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: _useSmartSuggestion,
                  activeThumbColor: AppTheme.lightGreen,
                  activeTrackColor: AppTheme.lightGreen.withValues(alpha: 0.3),
                  inactiveThumbColor: isDark ? Colors.white60 : Colors.grey.shade400,
                  inactiveTrackColor: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
                  onChanged: (value) {
                    setState(() {
                      _useSmartSuggestion = value;
                      if (_useSmartSuggestion) {
                        _wateringInterval = _calculateSuggestedWateringInterval().toDouble();
                      }
                    });
                    if (_useSmartSuggestion) {
                      _showSmartSuggestionSnackBar();
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          
          // Row 3: The Slider
          IgnorePointer(
            ignoring: _useSmartSuggestion,
            child: Opacity(
              opacity: _useSmartSuggestion ? 0.5 : 1.0,
              child: Column(
                children: [
                  SliderTheme(
                    data: SliderThemeData(
                      activeTrackColor: AppTheme.lightGreen,
                      inactiveTrackColor: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
                      thumbColor: AppTheme.lightGreen,
                      overlayColor: AppTheme.lightGreen.withValues(alpha: 0.15),
                      trackHeight: 6,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
                    ),
                    child: Slider(
                      value: _wateringInterval,
                      min: 1,
                      max: 30,
                      divisions: 29,
                      onChanged: (value) => setState(() => _wateringInterval = value),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '1 day',
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            color: isDark ? Colors.white.withValues(alpha: 0.4) : AppTheme.textDark.withValues(alpha: 0.4),
                          ),
                        ),
                        Text(
                          '30 days',
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            color: isDark ? Colors.white.withValues(alpha: 0.4) : AppTheme.textDark.withValues(alpha: 0.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Row 4: A small info banner if smart suggestion is enabled, or manual quick-suggest button if disabled
          if (_useSmartSuggestion) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: AppTheme.lightGreen,
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Interval is managed automatically. Modify sunlight, humidity, location, or species to update recommendation.',
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        height: 1.3,
                        color: AppTheme.lightGreen.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            Center(
              child: TextButton.icon(
                onPressed: _suggestWateringSchedule,
                icon: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppTheme.lightGreen,
                  size: 16,
                ),
                label: Text(
                  'Quick-Suggest Recommendation Once',
                  style: GoogleFonts.outfit(
                    color: AppTheme.lightGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  backgroundColor: AppTheme.lightGreen.withValues(alpha: 0.08),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(color: AppTheme.lightGreen.withValues(alpha: 0.15)),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─────────────────────── Sunlight ───────────────────────

  Widget _buildSunlightSelector() {
    return _buildChipSelector(
      label: '☀️ Sunlight Requirement',
      options: const {
        'low': 'Low ☁️',
        'medium': 'Medium 🌤️',
        'high': 'High ☀️',
      },
      selectedValue: _selectedSunlight,
      onSelected: (value) {
        setState(() {
          _selectedSunlight = value;
          _checkAndApplySmartSuggestion();
        });
      },
    );
  }

  // ─────────────────────── Humidity ───────────────────────

  Widget _buildHumiditySelector() {
    return _buildChipSelector(
      label: '💧 Humidity Requirement',
      options: const {
        'low': 'Low 🏜️',
        'medium': 'Medium 💧',
        'high': 'High 🌊',
      },
      selectedValue: _selectedHumidity,
      onSelected: (value) {
        setState(() {
          _selectedHumidity = value;
          _checkAndApplySmartSuggestion();
        });
      },
    );
  }

  // ─────────────────────── Chip Selector Builder ───────────────────────

  Widget _buildChipSelector({
    required String label,
    required Map<String, String> options,
    required String selectedValue,
    required ValueChanged<String> onSelected,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppTheme.cardDark : AppTheme.cardLight;
    final borderCol = isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFE5E9E4);
    final textCol = isDark ? Colors.white : AppTheme.textDark;
    final unselectedOptionBg = isDark ? AppTheme.cardDarkElevated.withValues(alpha: 0.5) : AppTheme.cardLightElevated;
    final optionBorderCol = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE5E9E4);
    final optionTextCol = isDark ? Colors.white.withValues(alpha: 0.6) : AppTheme.textDark.withValues(alpha: 0.6);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderCol),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: textCol,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: options.entries.map((entry) {
              final isSelected = entry.key == selectedValue;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: entry.key != options.keys.last ? 10 : 0,
                  ),
                  child: GestureDetector(
                    onTap: () => onSelected(entry.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOut,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.lightGreen.withValues(alpha: 0.2)
                            : unselectedOptionBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.lightGreen
                              : optionBorderCol,
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: AppTheme.lightGreen
                                      .withValues(alpha: 0.15),
                                  blurRadius: 8,
                                )
                              ]
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        entry.value,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w400,
                          color: isSelected
                              ? AppTheme.lightGreen
                              : optionTextCol,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ─────────────────────── Fertilizer ───────────────────────

  Widget _buildFertilizerField() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextFormField(
      controller: _fertilizerController,
      style: GoogleFonts.outfit(color: isDark ? Colors.white : AppTheme.textDark, fontSize: 16),
      decoration: const InputDecoration(
        labelText: 'Fertilizer (optional)',
        hintText: 'e.g. All-purpose 10-10-10',
        prefixIcon: Icon(Icons.science_rounded, color: AppTheme.lightGreen),
      ),
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _buildFertilizerIntervalSlider() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppTheme.cardDark : AppTheme.cardLight;
    final borderCol = isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFE5E9E4);
    final textCol = isDark ? Colors.white : AppTheme.textDark;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
      height: _hasFertilizer ? 158 : 0,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _hasFertilizer ? cardBg : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: _hasFertilizer
            ? Border.all(color: borderCol)
            : null,
      ),
      child: _hasFertilizer
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '🧪 Fertilizer Interval',
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: textCol,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.accentTeal.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Every ${_fertilizerInterval.round()} days',
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.accentTeal,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SliderTheme(
                    data: SliderThemeData(
                      activeTrackColor: AppTheme.accentTeal,
                      inactiveTrackColor:
                          isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
                      thumbColor: AppTheme.accentTeal,
                      overlayColor:
                          AppTheme.accentTeal.withValues(alpha: 0.15),
                      trackHeight: 6,
                      thumbShape:
                          const RoundSliderThumbShape(enabledThumbRadius: 10),
                      overlayShape:
                          const RoundSliderOverlayShape(overlayRadius: 20),
                    ),
                    child: Slider(
                      value: _fertilizerInterval,
                      min: 7,
                      max: 90,
                      divisions: 83,
                      onChanged: (value) =>
                          setState(() => _fertilizerInterval = value),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '7 days',
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            color: isDark ? Colors.white.withValues(alpha: 0.4) : AppTheme.textDark.withValues(alpha: 0.4),
                          ),
                        ),
                        Text(
                          '90 days',
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            color: isDark ? Colors.white.withValues(alpha: 0.4) : AppTheme.textDark.withValues(alpha: 0.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  // ─────────────────────── Action Buttons ───────────────────────

  Widget _buildSaveButton() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppTheme.lightGreen.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: _isSaving ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      widget.isEditing
                          ? Icons.check_rounded
                          : Icons.add_rounded,
                      color: isDark ? AppTheme.deepNavy : Colors.white,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.isEditing ? 'Save Changes' : 'Add Plant',
                      style: GoogleFonts.outfit(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppTheme.deepNavy : Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildCancelButton() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: () => Navigator.of(context).pop(),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: isDark ? Colors.white.withValues(alpha: 0.15) : const Color(0xFFE5E9E4)),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: Text(
          'Cancel',
          style: GoogleFonts.outfit(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white.withValues(alpha: 0.7) : AppTheme.textDark.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }

  int _calculateSuggestedWateringInterval() {
    double baseDays = 7.0;

    // 1. Get base from preset species if selected or matching typed text
    if (_selectedPresetSpecies != null && _selectedCategory != null) {
      final presets = _categoryPresets[_selectedCategory] ?? [];
      try {
        final preset = presets.firstWhere((p) => p.name == _selectedPresetSpecies);
        baseDays = preset.wateringIntervalDays.toDouble();
      } catch (_) {
        final preset = _findPresetForSpecies(_speciesController.text.trim());
        if (preset != null) {
          baseDays = preset.wateringIntervalDays.toDouble();
        }
      }
    } else {
      final preset = _findPresetForSpecies(_speciesController.text.trim());
      if (preset != null) {
        baseDays = preset.wateringIntervalDays.toDouble();
      }
    }

    // 2. Adjust for Sunlight
    if (_selectedSunlight == 'high') {
      baseDays *= 0.75; // dries out 25% faster
    } else if (_selectedSunlight == 'low') {
      baseDays *= 1.35; // dries out 35% slower
    }

    // 3. Adjust for Humidity
    if (_selectedHumidity == 'high') {
      baseDays *= 1.25; // stays damp 25% longer
    } else if (_selectedHumidity == 'low') {
      baseDays *= 0.85; // dries out 15% faster
    }

    // 4. Adjust for Location
    final location = _locationController.text.trim().toLowerCase();
    if (location.contains('balcony') ||
        location.contains('garden') ||
        location.contains('outdoor') ||
        location.contains('terrace')) {
      baseDays *= 0.8; // outdoor conditions dry faster
    } else if (location.contains('bathroom') || location.contains('shower')) {
      baseDays *= 1.2; // bathroom stays damp
    }

    int suggested = baseDays.round();
    return suggested.clamp(1, 30);
  }

  void _suggestWateringSchedule() {
    final suggested = _calculateSuggestedWateringInterval();
    setState(() {
      _wateringInterval = suggested.toDouble();
    });

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.auto_awesome_rounded, color: AppTheme.lightGreen),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Suggested every $suggested days based on species, sunlight, humidity, and location!',
                style: GoogleFonts.outfit(),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void applyCategoryPreset(_MultiAddPlantEntry entry, String newCategory) {
    entry.category = newCategory;
    if (newCategory == 'Custom / Other 🪴') {
      entry.isCustomSpecies = true;
      entry.selectedPresetSpecies = null;
      entry.speciesController.clear();
      entry.emoji = '🪴';
      entry.wateringIntervalDays = 7;
      entry.sunlight = 'medium';
      entry.humidity = 'medium';
    } else {
      entry.isCustomSpecies = false;
      final presets = _categoryPresets[newCategory] ?? [];
      if (presets.isNotEmpty) {
        final preset = presets.first;
        entry.selectedPresetSpecies = preset.name;
        entry.speciesController.text = preset.name;
        entry.emoji = preset.emoji;
        entry.wateringIntervalDays = preset.wateringIntervalDays;
        entry.sunlight = preset.sunlight;
        entry.humidity = preset.humidity;
      }
    }
  }

  void _addAnotherEntry() {
    setState(() {
      String prevLocation = '';
      if (_multiAddEntries.isNotEmpty) {
        prevLocation = _multiAddEntries.last.locationController.text.trim();
      }
      _multiAddEntries.add(_MultiAddPlantEntry(
        initialLocation: prevLocation,
        initialCategory: 'Foliage Plants 🌿',
      ));
    });
  }

  Future<void> _selectEmojiForEntry(BuildContext context, _MultiAddPlantEntry entry) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selected = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            'Choose an Emoji 🎨',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : AppTheme.textDark,
            ),
          ),
          content: SizedBox(
            width: 320,
            child: GridView.builder(
              shrinkWrap: true,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: _plantEmojis.length,
              itemBuilder: (context, idx) {
                final emoji = _plantEmojis[idx];
                return Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  child: Ink(
                    decoration: BoxDecoration(
                      color: emoji == entry.emoji
                          ? AppTheme.lightGreen.withValues(alpha: 0.15)
                          : (isDark ? Colors.white.withValues(alpha: 0.03) : Colors.black.withValues(alpha: 0.02)),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: emoji == entry.emoji
                            ? AppTheme.lightGreen
                            : (isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFE5E9E4)),
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.of(context).pop(emoji),
                      child: Container(
                        alignment: Alignment.center,
                        child: Text(emoji, style: const TextStyle(fontSize: 24)),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
    if (selected != null) {
      setState(() {
        entry.emoji = selected;
      });
    }
  }

  Widget _buildMultiAddCard(int index) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppTheme.cardDark : AppTheme.cardLight;
    final cardBgElevated = isDark ? AppTheme.cardDarkElevated : AppTheme.cardLightElevated;
    final borderCol = isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFE5E9E4);
    final borderColElevated = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE5E9E4);
    final textCol = isDark ? Colors.white : AppTheme.textDark;
    final dropdownColor = isDark ? AppTheme.cardDarkElevated : Colors.white;

    final entry = _multiAddEntries[index];
    final presets = _categoryPresets[entry.category] ?? [];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderCol),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Plant #X and delete button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppTheme.lightGreen.withValues(alpha: 0.15),
                    radius: 13,
                    child: Text(
                      '${index + 1}',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.lightGreen,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Plant #${index + 1}',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textCol,
                    ),
                  ),
                ],
              ),
              if (_multiAddEntries.length > 1)
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.dangerRed, size: 22),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    setState(() {
                      final removed = _multiAddEntries.removeAt(index);
                      removed.dispose();
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Row 1: Name and Category dropdown
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: entry.nameController,
                  style: GoogleFonts.outfit(color: textCol, fontSize: 15),
                  decoration: const InputDecoration(
                    labelText: 'Plant Name',
                    hintText: 'e.g. Living Room Fern',
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Required';
                    }
                    return null;
                  },
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: entry.category,
                  dropdownColor: dropdownColor,
                  style: GoogleFonts.outfit(color: textCol, fontSize: 15),
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.lightGreen),
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                  items: [
                    ..._categoryPresets.keys.map((cat) {
                      return DropdownMenuItem<String>(
                        value: cat,
                        child: Text(
                          cat.split(' ')[0],
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }),
                    const DropdownMenuItem<String>(
                      value: 'Custom / Other 🪴',
                      child: Text('Custom'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        applyCategoryPreset(entry, value);
                        // Auto-fill plant name if it's empty
                        if (entry.nameController.text.trim().isEmpty && !entry.isCustomSpecies) {
                          entry.nameController.text = entry.selectedPresetSpecies ?? '';
                        }
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Row 2: Species and Location
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: entry.isCustomSpecies || entry.category == 'Custom / Other 🪴'
                    ? TextFormField(
                        controller: entry.speciesController,
                        style: GoogleFonts.outfit(color: textCol, fontSize: 15),
                        decoration: InputDecoration(
                          labelText: 'Species',
                          hintText: 'e.g. Fern',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          suffixIcon: entry.category != 'Custom / Other 🪴'
                              ? IconButton(
                                  icon: const Icon(Icons.list_alt_rounded, color: AppTheme.lightGreen, size: 18),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () {
                                    setState(() {
                                      entry.isCustomSpecies = false;
                                      entry.selectedPresetSpecies = null;
                                    });
                                  },
                                )
                              : null,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Required';
                          }
                          return null;
                        },
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                      )
                    : DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: entry.selectedPresetSpecies,
                        dropdownColor: dropdownColor,
                        style: GoogleFonts.outfit(color: textCol, fontSize: 15),
                        icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.lightGreen),
                        decoration: const InputDecoration(
                          labelText: 'Species Preset',
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        ),
                        items: [
                          ...presets.map((preset) {
                            return DropdownMenuItem<String>(
                              value: preset.name,
                              child: Text(
                                preset.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }),
                          DropdownMenuItem<String>(
                            value: '__custom__',
                            child: Text(
                              'Custom...',
                              style: GoogleFonts.outfit(fontStyle: FontStyle.italic),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == '__custom__') {
                            setState(() {
                              entry.isCustomSpecies = true;
                              entry.selectedPresetSpecies = null;
                              entry.speciesController.clear();
                            });
                          } else if (value != null) {
                            final preset = presets.firstWhere((p) => p.name == value);
                            setState(() {
                              entry.selectedPresetSpecies = value;
                              entry.speciesController.text = preset.name;
                              entry.emoji = preset.emoji;
                              entry.wateringIntervalDays = preset.wateringIntervalDays;
                              entry.sunlight = preset.sunlight;
                              entry.humidity = preset.humidity;

                              if (entry.nameController.text.trim().isEmpty) {
                                entry.nameController.text = preset.name;
                              }
                            });
                          }
                        },
                        validator: (value) {
                          if (value == null && !entry.isCustomSpecies) {
                            return 'Required';
                          }
                          return null;
                        },
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: entry.locationController,
                  style: GoogleFonts.outfit(color: textCol, fontSize: 15),
                  decoration: const InputDecoration(
                    labelText: 'Location',
                    hintText: 'e.g. Living Room',
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Row 3: Emoji selection button, Watering Interval dropdown, Sunlight dropdown
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Emoji Selector
              Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: Ink(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: cardBgElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColElevated),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _selectEmojiForEntry(context, entry),
                    child: Center(
                      child: Text(
                        entry.emoji,
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Watering interval dropdown
              Expanded(
                child: DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: entry.wateringIntervalDays,
                  dropdownColor: dropdownColor,
                  style: GoogleFonts.outfit(color: textCol, fontSize: 15),
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.lightGreen),
                  decoration: const InputDecoration(
                    labelText: 'Watering Interval',
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                  items: List.generate(30, (i) => i + 1).map((days) {
                    return DropdownMenuItem<int>(
                      value: days,
                      child: Text('$days day${days == 1 ? '' : 's'}'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        entry.wateringIntervalDays = value;
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),

              // Sunlight dropdown
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: entry.sunlight,
                  dropdownColor: dropdownColor,
                  style: GoogleFonts.outfit(color: textCol, fontSize: 15),
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.lightGreen),
                  decoration: const InputDecoration(
                    labelText: 'Sunlight',
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                  items: const [
                    DropdownMenuItem<String>(value: 'low', child: Text('Low')),
                    DropdownMenuItem<String>(value: 'medium', child: Text('Medium')),
                    DropdownMenuItem<String>(value: 'high', child: Text('High')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        entry.sunlight = value;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAddAnotherButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: _addAnotherEntry,
        icon: const Icon(Icons.add_circle_outline_rounded, color: AppTheme.lightGreen),
        label: Text(
          'Add Another Plant/Flower',
          style: GoogleFonts.outfit(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.lightGreen,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppTheme.lightGreen, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          backgroundColor: AppTheme.lightGreen.withValues(alpha: 0.05),
        ),
      ),
    );
  }

  Widget _buildMultiAddSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppTheme.lightGreen.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: _isSaving ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.done_all_rounded,
                      color: AppTheme.deepNavy,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Add ${_multiAddEntries.length} Plant${_multiAddEntries.length == 1 ? '' : 's'}',
                      style: GoogleFonts.outfit(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.deepNavy,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _MultiAddPlantEntry {
  final TextEditingController nameController;
  final TextEditingController speciesController;
  final TextEditingController locationController;

  String category;
  String? selectedPresetSpecies;
  bool isCustomSpecies;
  String emoji;
  int wateringIntervalDays;
  String sunlight; // 'low', 'medium', 'high'
  String humidity; // 'low', 'medium', 'high'

  _MultiAddPlantEntry({
    required String initialLocation,
    String? initialCategory,
  })  : nameController = TextEditingController(),
        speciesController = TextEditingController(text: 'Monstera Deliciosa'),
        locationController = TextEditingController(text: initialLocation),
        category = initialCategory ?? 'Foliage Plants 🌿',
        selectedPresetSpecies = 'Monstera Deliciosa',
        isCustomSpecies = false,
        emoji = '🌿',
        wateringIntervalDays = 7,
        sunlight = 'medium',
        humidity = 'medium';

  void dispose() {
    nameController.dispose();
    speciesController.dispose();
    locationController.dispose();
  }
}

// Preset classes & helper functions
class PlantPreset {
  final String name;
  final String emoji;
  final int wateringIntervalDays;
  final String sunlight;
  final String humidity;
  final String? fertilizer;
  final int? fertilizerIntervalDays;

  const PlantPreset({
    required this.name,
    required this.emoji,
    required this.wateringIntervalDays,
    required this.sunlight,
    required this.humidity,
    this.fertilizer,
    this.fertilizerIntervalDays,
  });
}

final Map<String, List<PlantPreset>> _categoryPresets = {
  'Foliage Plants 🌿': [
    const PlantPreset(name: 'Monstera Deliciosa', emoji: '🌿', wateringIntervalDays: 7, sunlight: 'medium', humidity: 'medium'),
    const PlantPreset(name: 'Golden Pothos', emoji: '🍃', wateringIntervalDays: 7, sunlight: 'medium', humidity: 'medium'),
    const PlantPreset(name: 'Fiddle Leaf Fig', emoji: '🌳', wateringIntervalDays: 7, sunlight: 'high', humidity: 'medium'),
    const PlantPreset(name: 'Spider Plant', emoji: '🌿', wateringIntervalDays: 6, sunlight: 'medium', humidity: 'medium'),
    const PlantPreset(name: 'Calathea', emoji: '🌿', wateringIntervalDays: 5, sunlight: 'low', humidity: 'high'),
    const PlantPreset(name: 'ZZ Plant', emoji: '🌿', wateringIntervalDays: 14, sunlight: 'low', humidity: 'low'),
    const PlantPreset(name: 'Chinese Evergreen', emoji: '🌿', wateringIntervalDays: 8, sunlight: 'low', humidity: 'medium'),
    const PlantPreset(name: 'Heartleaf Philodendron', emoji: '🌿', wateringIntervalDays: 7, sunlight: 'medium', humidity: 'medium'),
  ],
  'Succulents & Cacti 🌵': [
    const PlantPreset(name: 'Aloe Vera', emoji: '🌵', wateringIntervalDays: 14, sunlight: 'high', humidity: 'low'),
    const PlantPreset(name: 'Jade Plant', emoji: '🪴', wateringIntervalDays: 14, sunlight: 'high', humidity: 'low'),
    const PlantPreset(name: 'Echeveria', emoji: '🌵', wateringIntervalDays: 14, sunlight: 'high', humidity: 'low'),
    const PlantPreset(name: 'Snake Plant', emoji: '🌿', wateringIntervalDays: 14, sunlight: 'medium', humidity: 'low'),
    const PlantPreset(name: 'Zebra Haworthia', emoji: '🌵', wateringIntervalDays: 14, sunlight: 'medium', humidity: 'low'),
    const PlantPreset(name: 'Golden Barrel Cactus', emoji: '🌵', wateringIntervalDays: 21, sunlight: 'high', humidity: 'low'),
  ],
  'Ferns 🌱': [
    const PlantPreset(name: 'Boston Fern', emoji: '🌱', wateringIntervalDays: 4, sunlight: 'medium', humidity: 'high'),
    const PlantPreset(name: 'Maidenhair Fern', emoji: '🌱', wateringIntervalDays: 3, sunlight: 'medium', humidity: 'high'),
    const PlantPreset(name: 'Staghorn Fern', emoji: '🌿', wateringIntervalDays: 5, sunlight: 'medium', humidity: 'high'),
    const PlantPreset(name: 'Bird\'s Nest Fern', emoji: '🌱', wateringIntervalDays: 6, sunlight: 'medium', humidity: 'high'),
  ],
  'Flowering Plants 🌸': [
    const PlantPreset(name: 'Peace Lily', emoji: '🌸', wateringIntervalDays: 5, sunlight: 'medium', humidity: 'high'),
    const PlantPreset(name: 'Moth Orchid', emoji: '🌺', wateringIntervalDays: 7, sunlight: 'medium', humidity: 'high'),
    const PlantPreset(name: 'Anthurium', emoji: '🌸', wateringIntervalDays: 6, sunlight: 'medium', humidity: 'high'),
    const PlantPreset(name: 'African Violet', emoji: '🌸', wateringIntervalDays: 6, sunlight: 'medium', humidity: 'medium'),
    const PlantPreset(name: 'Begonia', emoji: '🌸', wateringIntervalDays: 5, sunlight: 'medium', humidity: 'medium'),
  ],
  'Palms & Trees 🌴': [
    const PlantPreset(name: 'Parlor Palm', emoji: '🌴', wateringIntervalDays: 7, sunlight: 'medium', humidity: 'medium'),
    const PlantPreset(name: 'Areca Palm', emoji: '🌴', wateringIntervalDays: 6, sunlight: 'high', humidity: 'high'),
    const PlantPreset(name: 'Ponytail Palm', emoji: '🌴', wateringIntervalDays: 14, sunlight: 'high', humidity: 'low'),
    const PlantPreset(name: 'Rubber Tree', emoji: '🌳', wateringIntervalDays: 7, sunlight: 'medium', humidity: 'medium'),
    const PlantPreset(name: 'Weeping Fig', emoji: '🌳', wateringIntervalDays: 7, sunlight: 'high', humidity: 'medium'),
  ],
  'Herbs & Veggies 🍀': [
    const PlantPreset(name: 'Sweet Basil', emoji: '🌿', wateringIntervalDays: 3, sunlight: 'high', humidity: 'medium'),
    const PlantPreset(name: 'Spearmint', emoji: '🌿', wateringIntervalDays: 3, sunlight: 'medium', humidity: 'high'),
    const PlantPreset(name: 'Rosemary', emoji: '🌿', wateringIntervalDays: 10, sunlight: 'high', humidity: 'low'),
    const PlantPreset(name: 'English Lavender', emoji: '🪻', wateringIntervalDays: 10, sunlight: 'high', humidity: 'low'),
    const PlantPreset(name: 'Thyme', emoji: '🌿', wateringIntervalDays: 7, sunlight: 'high', humidity: 'low'),
  ],
};

PlantPreset? _findPresetForSpecies(String species) {
  for (final category in _categoryPresets.keys) {
    final presets = _categoryPresets[category]!;
    for (final preset in presets) {
      if (preset.name.toLowerCase() == species.toLowerCase()) {
        return preset;
      }
    }
  }
  return null;
}

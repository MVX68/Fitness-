import 'package:flutter/material.dart';
import 'package:iron_log/core/constants/app_theme.dart';
import 'package:iron_log/core/database/database.dart';
import 'package:iron_log/core/utils/haptics.dart';

class ExerciseSelector extends StatefulWidget {
  final List<Exercise> exercises;
  final String? selectedExerciseId;
  final Function(String) onExerciseSelected;

  const ExerciseSelector({
    super.key,
    required this.exercises,
    required this.selectedExerciseId,
    required this.onExerciseSelected,
  });

  @override
  State<ExerciseSelector> createState() => _ExerciseSelectorState();
}

class _ExerciseSelectorState extends State<ExerciseSelector> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCategory;

  List<Exercise> get filteredExercises {
    var filtered = widget.exercises;

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((e) {
        return e.name.toLowerCase().contains(query) ||
            (e.nameEn?.toLowerCase().contains(query) ?? false);
      }).toList();
    }

    if (_selectedCategory != null) {
      filtered = filtered.where((e) => e.category == _selectedCategory).toList();
    }

    return filtered;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showExercisePicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.backgroundSecondary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => _ExercisePickerContent(
          exercises: widget.exercises,
          scrollController: scrollController,
          onExerciseSelected: (exerciseId) {
            Navigator.of(context).pop();
            widget.onExerciseSelected(exerciseId);
            Haptics.selection();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedExercise = widget.selectedExerciseId != null
        ? widget.exercises.firstWhere(
            (e) => e.id == widget.selectedExerciseId,
            orElse: () => widget.exercises.first,
          )
        : null;

    return GestureDetector(
      onTap: _showExercisePicker,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.backgroundSecondary,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: widget.selectedExerciseId != null
                ? AppColors.accentPrimary.withOpacity(0.5)
                : AppColors.backgroundTertiary,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.backgroundTertiary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _getEquipmentIcon(selectedExercise?.equipmentId),
                color: AppColors.accentPrimary,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    selectedExercise?.name ?? 'Sélectionner un exercice',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: selectedExercise != null
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                  if (selectedExercise != null)
                    Text(
                      _getCategoryLabel(selectedExercise.category),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  IconData _getEquipmentIcon(String? equipmentId) {
    switch (equipmentId) {
      case 'barbell':
        return Icons.fitness_center;
      case 'dumbbell':
        return Icons.fitness_center;
      case 'cable':
        return Icons.sync_alt;
      case 'machine':
        return Icons.settings;
      case 'bodyweight':
        return Icons.accessibility_new;
      default:
        return Icons.fitness_center;
    }
  }

  String _getCategoryLabel(String category) {
    switch (category) {
      case 'compound':
        return 'Compound';
      case 'isolation':
        return 'Isolation';
      case 'cardio':
        return 'Cardio';
      case 'mobility':
        return 'Mobilité';
      default:
        return category;
    }
  }
}

class _ExercisePickerContent extends StatefulWidget {
  final List<Exercise> exercises;
  final ScrollController scrollController;
  final Function(String) onExerciseSelected;

  const _ExercisePickerContent({
    required this.exercises,
    required this.scrollController,
    required this.onExerciseSelected,
  });

  @override
  State<_ExercisePickerContent> createState() => _ExercisePickerContentState();
}

class _ExercisePickerContentState extends State<_ExercisePickerContent> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedMovement;

  List<Exercise> get filteredExercises {
    var filtered = widget.exercises;

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((e) {
        return e.name.toLowerCase().contains(query) ||
            (e.nameEn?.toLowerCase().contains(query) ?? false);
      }).toList();
    }

    if (_selectedMovement != null) {
      filtered = filtered.where((e) => e.movementType == _selectedMovement).toList();
    }

    return filtered;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Handle
        Container(
          margin: const EdgeInsets.only(top: 8),
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.backgroundTertiary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 16),

        // Title
        const Text(
          'Choisir un exercice',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 16),

        // Search
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _searchController,
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
            decoration: InputDecoration(
              hintText: 'Rechercher...',
              prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: AppColors.textSecondary),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                        });
                      },
                    )
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Movement type filter
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _FilterChip(
                label: 'Tous',
                isSelected: _selectedMovement == null,
                onTap: () {
                  setState(() {
                    _selectedMovement = null;
                  });
                },
              ),
              _FilterChip(
                label: 'Push',
                isSelected: _selectedMovement == 'push',
                onTap: () {
                  setState(() {
                    _selectedMovement = 'push';
                  });
                },
              ),
              _FilterChip(
                label: 'Pull',
                isSelected: _selectedMovement == 'pull',
                onTap: () {
                  setState(() {
                    _selectedMovement = 'pull';
                  });
                },
              ),
              _FilterChip(
                label: 'Legs',
                isSelected: _selectedMovement == 'legs',
                onTap: () {
                  setState(() {
                    _selectedMovement = 'legs';
                  });
                },
              ),
              _FilterChip(
                label: 'Core',
                isSelected: _selectedMovement == 'core',
                onTap: () {
                  setState(() {
                    _selectedMovement = 'core';
                  });
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Exercise list
        Expanded(
          child: ListView.builder(
            controller: widget.scrollController,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: filteredExercises.length,
            itemBuilder: (context, index) {
              final exercise = filteredExercises[index];
              return _ExerciseListItem(
                exercise: exercise,
                onTap: () => widget.onExerciseSelected(exercise.id),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.accentPrimary.withOpacity(0.2)
              : AppColors.backgroundTertiary,
          borderRadius: BorderRadius.circular(20),
          border: isSelected
              ? Border.all(color: AppColors.accentPrimary)
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? AppColors.accentPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _ExerciseListItem extends StatelessWidget {
  final Exercise exercise;
  final VoidCallback onTap;

  const _ExerciseListItem({
    required this.exercise,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.backgroundTertiary,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.backgroundSecondary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _getEquipmentIcon(exercise.equipmentId),
                color: AppColors.textSecondary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Row(
                    children: [
                      _TagLabel(
                        label: _getMovementLabel(exercise.movementType),
                        color: _getMovementColor(exercise.movementType),
                      ),
                      if (exercise.isUnilateral) ...[
                        const SizedBox(width: 4),
                        _TagLabel(
                          label: 'Uni',
                          color: AppColors.accentInfo,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }

  IconData _getEquipmentIcon(String? equipmentId) {
    switch (equipmentId) {
      case 'barbell':
        return Icons.fitness_center;
      case 'dumbbell':
        return Icons.fitness_center;
      case 'cable':
        return Icons.sync_alt;
      case 'machine':
        return Icons.settings;
      case 'bodyweight':
        return Icons.accessibility_new;
      default:
        return Icons.fitness_center;
    }
  }

  String _getMovementLabel(String movementType) {
    switch (movementType) {
      case 'push':
        return 'Push';
      case 'pull':
        return 'Pull';
      case 'legs':
        return 'Legs';
      case 'core':
        return 'Core';
      default:
        return movementType;
    }
  }

  Color _getMovementColor(String movementType) {
    switch (movementType) {
      case 'push':
        return AppColors.accentSecondary;
      case 'pull':
        return AppColors.accentInfo;
      case 'legs':
        return AppColors.accentPrimary;
      case 'core':
        return AppColors.accentWarning;
      default:
        return AppColors.textSecondary;
    }
  }
}

class _TagLabel extends StatelessWidget {
  final String label;
  final Color color;

  const _TagLabel({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }
}

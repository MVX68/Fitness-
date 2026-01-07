import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iron_log/core/constants/app_theme.dart';
import 'package:iron_log/core/constants/app_constants.dart';
import 'package:iron_log/core/utils/haptics.dart';
import 'package:iron_log/features/session/presentation/providers/session_provider.dart';

class SetInputCard extends ConsumerStatefulWidget {
  final String exerciseId;
  final String exerciseName;
  final int setNumber;
  final bool isUnilateral;
  final int defaultRest;
  final void Function({
    required int defaultRestSeconds,
    required String exerciseName,
    required int setNumber,
  }) onSetAdded;

  const SetInputCard({
    super.key,
    required this.exerciseId,
    required this.exerciseName,
    required this.setNumber,
    required this.isUnilateral,
    required this.defaultRest,
    required this.onSetAdded,
  });

  @override
  ConsumerState<SetInputCard> createState() => _SetInputCardState();
}

class _SetInputCardState extends ConsumerState<SetInputCard> {
  double _weight = 20;
  int _reps = 10;
  double? _rpe;
  int _tags = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSuggestion();
  }

  @override
  void didUpdateWidget(SetInputCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exerciseId != widget.exerciseId) {
      _loadSuggestion();
    }
  }

  Future<void> _loadSuggestion() async {
    setState(() => _isLoading = true);

    final suggestion = await ref
        .read(activeSessionProvider.notifier)
        .getSuggestion(widget.exerciseId);

    setState(() {
      _weight = suggestion.weight;
      _reps = suggestion.reps;
      _rpe = suggestion.rpe;
      _tags = 0;
      _isLoading = false;
    });
  }

  void _incrementWeight(double delta) {
    setState(() {
      _weight = (_weight + delta).clamp(0, 500);
    });
    Haptics.increment();
  }

  void _incrementReps(int delta) {
    setState(() {
      _reps = (_reps + delta).clamp(0, 100);
    });
    Haptics.increment();
  }

  void _toggleTag(int tag) {
    setState(() {
      if (SetTags.hasTag(_tags, tag)) {
        _tags = SetTags.removeTag(_tags, tag);
      } else {
        _tags = SetTags.addTag(_tags, tag);
        // Warmup is exclusive
        if (tag == SetTags.warmup) {
          _tags = SetTags.removeTag(_tags, SetTags.failure);
          _tags = SetTags.removeTag(_tags, SetTags.dropSet);
        } else if (tag == SetTags.failure || tag == SetTags.dropSet) {
          _tags = SetTags.removeTag(_tags, SetTags.warmup);
        }
      }
    });
    Haptics.light();
  }

  void _setRPE(double value) {
    setState(() {
      _rpe = value;
    });
    Haptics.selection();
  }

  Future<void> _validateSet() async {
    if (_weight <= 0 && !SetTags.hasTag(_tags, SetTags.warmup)) {
      // Allow 0 weight for bodyweight exercises
    }

    await ref.read(activeSessionProvider.notifier).addSet(
          exerciseId: widget.exerciseId,
          weight: _weight,
          reps: _reps,
          rpe: _rpe,
          tags: _tags,
        );

    // Trigger callback with rest time and exercise info for Live Activity
    widget.onSetAdded(
      defaultRestSeconds: widget.defaultRest,
      exerciseName: widget.exerciseName,
      setNumber: widget.setNumber,
    );

    // Reset for next set (keep same values for quick logging)
    setState(() {
      _tags = 0;
      _rpe = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final isWarmup = SetTags.hasTag(_tags, SetTags.warmup);

    return Card(
      color: AppColors.backgroundSecondary,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isWarmup
                        ? AppColors.tagWarmup.withOpacity(0.3)
                        : AppColors.accentPrimary.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Série ${widget.setNumber}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isWarmup ? AppColors.tagWarmup : AppColors.accentPrimary,
                    ),
                  ),
                ),
                const Spacer(),
                if (isWarmup)
                  const Text(
                    'Échauffement',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.tagWarmup,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),

            // Weight & Reps inputs
            Row(
              children: [
                // Weight
                Expanded(
                  child: _NumberInput(
                    value: _weight,
                    label: 'kg',
                    sublabel: widget.isUnilateral ? '/main' : null,
                    onIncrement: () => _incrementWeight(2.5),
                    onDecrement: () => _incrementWeight(-2.5),
                    onLongPressIncrement: () => _incrementWeight(5),
                    onLongPressDecrement: () => _incrementWeight(-5),
                  ),
                ),
                const SizedBox(width: 16),
                const Text(
                  '×',
                  style: TextStyle(
                    fontSize: 24,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 16),
                // Reps
                Expanded(
                  child: _NumberInput(
                    value: _reps.toDouble(),
                    label: 'reps',
                    isInteger: true,
                    onIncrement: () => _incrementReps(1),
                    onDecrement: () => _incrementReps(-1),
                    onLongPressIncrement: () => _incrementReps(5),
                    onLongPressDecrement: () => _incrementReps(-5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // RPE selector
            Text(
              'RPE (optionnel)',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 8),
            _RPESelector(
              selectedRPE: _rpe,
              onSelected: _setRPE,
            ),
            const SizedBox(height: 16),

            // Tags
            Text(
              'Tags',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _TagButton(
                  label: 'Warm-up',
                  isSelected: SetTags.hasTag(_tags, SetTags.warmup),
                  color: AppColors.tagWarmup,
                  onTap: () => _toggleTag(SetTags.warmup),
                ),
                _TagButton(
                  label: 'Failure',
                  isSelected: SetTags.hasTag(_tags, SetTags.failure),
                  color: AppColors.tagFailure,
                  onTap: () => _toggleTag(SetTags.failure),
                ),
                _TagButton(
                  label: 'Drop Set',
                  isSelected: SetTags.hasTag(_tags, SetTags.dropSet),
                  color: AppColors.tagDropSet,
                  onTap: () => _toggleTag(SetTags.dropSet),
                ),
                _TagButton(
                  label: 'Myo-reps',
                  isSelected: SetTags.hasTag(_tags, SetTags.myoReps),
                  color: AppColors.tagMyoReps,
                  onTap: () => _toggleTag(SetTags.myoReps),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Validate button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _validateSet,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isWarmup
                      ? AppColors.tagWarmup
                      : AppColors.accentPrimary,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check, size: 24),
                    const SizedBox(width: 8),
                    Text(
                      isWarmup ? 'Valider Warm-up' : 'Valider Série',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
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

class _NumberInput extends StatelessWidget {
  final double value;
  final String label;
  final String? sublabel;
  final bool isInteger;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onLongPressIncrement;
  final VoidCallback onLongPressDecrement;

  const _NumberInput({
    required this.value,
    required this.label,
    this.sublabel,
    this.isInteger = false,
    required this.onIncrement,
    required this.onDecrement,
    required this.onLongPressIncrement,
    required this.onLongPressDecrement,
  });

  @override
  Widget build(BuildContext context) {
    final displayValue = isInteger ? value.toInt().toString() : value.toString();

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          decoration: BoxDecoration(
            color: AppColors.backgroundTertiary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text(
                displayValue,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (sublabel != null)
                    Text(
                      ' $sublabel',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textTertiary,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: onDecrement,
                onLongPress: onLongPressDecrement,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundTertiary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.remove,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: onIncrement,
                onLongPress: onLongPressIncrement,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundTertiary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.add,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RPESelector extends StatelessWidget {
  final double? selectedRPE;
  final Function(double) onSelected;

  const _RPESelector({
    required this.selectedRPE,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [6, 7, 8, 9, 10].map((rpe) {
        final isSelected = selectedRPE == rpe.toDouble();
        return GestureDetector(
          onTap: () => onSelected(rpe.toDouble()),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isSelected
                  ? _rpeColor(rpe)
                  : AppColors.backgroundTertiary,
              borderRadius: BorderRadius.circular(8),
              border: isSelected
                  ? Border.all(color: _rpeColor(rpe), width: 2)
                  : null,
            ),
            child: Center(
              child: Text(
                '$rpe',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isSelected
                      ? AppColors.backgroundPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Color _rpeColor(int rpe) {
    switch (rpe) {
      case 6:
      case 7:
        return AppColors.accentPrimary;
      case 8:
        return AppColors.accentWarning;
      case 9:
        return AppColors.accentSecondary;
      case 10:
        return AppColors.accentDanger;
      default:
        return AppColors.textSecondary;
    }
  }
}

class _TagButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _TagButton({
    required this.label,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.3) : AppColors.backgroundTertiary,
          borderRadius: BorderRadius.circular(8),
          border: isSelected ? Border.all(color: color, width: 1) : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? color : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

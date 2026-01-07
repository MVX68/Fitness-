import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iron_log/core/constants/app_theme.dart';
import 'package:iron_log/core/constants/app_constants.dart';
import 'package:iron_log/core/database/database.dart';
import 'package:iron_log/core/utils/calculations.dart';
import 'package:iron_log/core/utils/haptics.dart';
import 'package:iron_log/features/session/presentation/providers/session_provider.dart';
import 'package:iron_log/features/session/presentation/widgets/set_input_card.dart';
import 'package:iron_log/features/session/presentation/widgets/rest_timer_widget.dart';
import 'package:iron_log/features/session/presentation/widgets/exercise_selector.dart';

class ActiveSessionScreen extends ConsumerStatefulWidget {
  const ActiveSessionScreen({super.key});

  @override
  ConsumerState<ActiveSessionScreen> createState() => _ActiveSessionScreenState();
}

class _ActiveSessionScreenState extends ConsumerState<ActiveSessionScreen> {
  String? _selectedExerciseId;
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sessionState = ref.watch(activeSessionProvider);
    final timerState = ref.watch(restTimerProvider);

    if (sessionState.isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundPrimary,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!sessionState.hasActiveWorkout) {
      return Scaffold(
        backgroundColor: AppColors.backgroundPrimary,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Aucune séance active'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Retour'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => _showExitDialog(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              sessionState.workout!.name ?? 'Séance',
              style: const TextStyle(fontSize: 16),
            ),
            Text(
              _formatElapsedTime(sessionState.elapsedTime),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => _finishWorkout(context),
            child: const Text(
              'Terminer',
              style: TextStyle(color: AppColors.accentPrimary),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Rest Timer (if running)
          if (timerState.isRunning) const RestTimerWidget(),

          // Stats bar
          _StatsBar(sessionState: sessionState),

          // Main content
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Exercise selector
                  ExerciseSelector(
                    exercises: sessionState.exercises,
                    selectedExerciseId: _selectedExerciseId,
                    onExerciseSelected: (exerciseId) {
                      setState(() {
                        _selectedExerciseId = exerciseId;
                      });
                    },
                  ),

                  const SizedBox(height: 24),

                  // Current exercise sets
                  if (_selectedExerciseId != null)
                    _ExerciseSetsSection(
                      exerciseId: _selectedExerciseId!,
                      sessionState: sessionState,
                      onSetAdded: _onSetAdded,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onSetAdded({
    required int defaultRestSeconds,
    required String exerciseName,
    required int setNumber,
  }) {
    // Start rest timer with Live Activity support
    ref.read(restTimerProvider.notifier).start(
      defaultRestSeconds,
      exerciseName: exerciseName,
      setNumber: setNumber,
      onComplete: () {
        Haptics.timerEnd();
      },
    );
    Haptics.success();
  }

  void _showExitDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.backgroundSecondary,
        title: const Text('Quitter la séance ?'),
        content: const Text(
          'La séance sera sauvegardée et vous pourrez la reprendre plus tard.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Continuer'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Minimiser'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await ref.read(activeSessionProvider.notifier).abandonWorkout();
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            },
            child: const Text(
              'Abandonner',
              style: TextStyle(color: AppColors.accentDanger),
            ),
          ),
        ],
      ),
    );
  }

  void _finishWorkout(BuildContext context) async {
    final sessionState = ref.read(activeSessionProvider);

    if (sessionState.sets.isEmpty) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.backgroundSecondary,
          title: const Text('Séance vide'),
          content: const Text('Aucune série enregistrée. Abandonner la séance ?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Continuer'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await ref.read(activeSessionProvider.notifier).abandonWorkout();
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
              },
              child: const Text(
                'Abandonner',
                style: TextStyle(color: AppColors.accentDanger),
              ),
            ),
          ],
        ),
      );
      return;
    }

    // Show summary and finish
    await ref.read(activeSessionProvider.notifier).finishWorkout();
    if (context.mounted) {
      Haptics.success();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Séance terminée ! ${Calculations.formatVolume(sessionState.totalVolume)} de volume total',
          ),
          backgroundColor: AppColors.accentPrimary,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  String _formatElapsedTime(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;

    if (hours > 0) {
      return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
    }
    return '${minutes}:${seconds.toString().padLeft(2, '0')}';
  }
}

class _StatsBar extends StatelessWidget {
  final ActiveSessionState sessionState;

  const _StatsBar({required this.sessionState});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.backgroundSecondary,
        border: Border(
          bottom: BorderSide(color: AppColors.backgroundTertiary),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatItem(
            label: 'Séries',
            value: sessionState.workingSetCount.toString(),
          ),
          _StatItem(
            label: 'Volume',
            value: Calculations.formatVolume(sessionState.totalVolume),
          ),
          _StatItem(
            label: 'Exercices',
            value: sessionState.setsByExercise.keys.length.toString(),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;

  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _ExerciseSetsSection extends ConsumerStatefulWidget {
  final String exerciseId;
  final ActiveSessionState sessionState;
  final void Function({
    required int defaultRestSeconds,
    required String exerciseName,
    required int setNumber,
  }) onSetAdded;

  const _ExerciseSetsSection({
    required this.exerciseId,
    required this.sessionState,
    required this.onSetAdded,
  });

  @override
  ConsumerState<_ExerciseSetsSection> createState() => _ExerciseSetsSectionState();
}

class _ExerciseSetsSectionState extends ConsumerState<_ExerciseSetsSection> {
  @override
  Widget build(BuildContext context) {
    final exercise = widget.sessionState.exercises.firstWhere(
      (e) => e.id == widget.exerciseId,
    );
    final sets = widget.sessionState.setsByExercise[widget.exerciseId] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Exercise header
        Row(
          children: [
            Expanded(
              child: Text(
                exercise.name,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (exercise.isUnilateral)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.accentInfo.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'Unilatéral',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.accentInfo,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),

        // Completed sets
        ...sets.asMap().entries.map((entry) {
          final index = entry.key;
          final set = entry.value;
          return _CompletedSetRow(
            setNumber: index + 1,
            set: set,
            isUnilateral: exercise.isUnilateral,
            onDelete: () async {
              await ref.read(activeSessionProvider.notifier).deleteSet(set.id);
              Haptics.light();
            },
          );
        }),

        const SizedBox(height: 16),

        // New set input
        SetInputCard(
          exerciseId: widget.exerciseId,
          exerciseName: exercise.name,
          setNumber: sets.length + 1,
          isUnilateral: exercise.isUnilateral,
          defaultRest: exercise.defaultRest,
          onSetAdded: widget.onSetAdded,
        ),
      ],
    );
  }
}

class _CompletedSetRow extends StatelessWidget {
  final int setNumber;
  final Set set;
  final bool isUnilateral;
  final VoidCallback onDelete;

  const _CompletedSetRow({
    required this.setNumber,
    required this.set,
    required this.isUnilateral,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isWarmup = SetTags.hasTag(set.tags, SetTags.warmup);
    final isFailure = SetTags.hasTag(set.tags, SetTags.failure);
    final isPR = SetTags.hasTag(set.tags, SetTags.pr);

    return Dismissible(
      key: Key(set.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: AppColors.accentDanger,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isWarmup
              ? AppColors.backgroundTertiary.withOpacity(0.5)
              : AppColors.backgroundSecondary,
          borderRadius: BorderRadius.circular(8),
          border: isPR
              ? Border.all(color: AppColors.tagPR, width: 2)
              : null,
        ),
        child: Row(
          children: [
            // Set number
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isWarmup
                    ? AppColors.tagWarmup.withOpacity(0.3)
                    : AppColors.accentPrimary.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '$setNumber',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isWarmup ? AppColors.tagWarmup : AppColors.accentPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Weight
            Expanded(
              child: Row(
                children: [
                  Text(
                    '${set.weight}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isWarmup ? AppColors.textSecondary : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    ' kg',
                    style: TextStyle(
                      fontSize: 14,
                      color: isWarmup ? AppColors.textTertiary : AppColors.textSecondary,
                    ),
                  ),
                  if (isUnilateral)
                    Text(
                      ' /main',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.textTertiary,
                      ),
                    ),
                ],
              ),
            ),

            // Reps
            Text(
              '× ${set.reps}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isWarmup ? AppColors.textSecondary : AppColors.textPrimary,
              ),
            ),

            const SizedBox(width: 12),

            // Tags
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isWarmup)
                  _TagChip(label: 'W', color: AppColors.tagWarmup),
                if (isFailure)
                  _TagChip(label: 'F', color: AppColors.tagFailure),
                if (isPR)
                  _TagChip(label: 'PR', color: AppColors.tagPR),
              ],
            ),

            // Check icon
            const SizedBox(width: 8),
            const Icon(
              Icons.check_circle,
              color: AppColors.accentPrimary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;
  final Color color;

  const _TagChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}

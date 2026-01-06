import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iron_log/core/constants/app_theme.dart';
import 'package:iron_log/core/utils/calculations.dart';
import 'package:iron_log/core/utils/haptics.dart';
import 'package:iron_log/features/session/presentation/providers/session_provider.dart';

class RestTimerWidget extends ConsumerWidget {
  const RestTimerWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timerState = ref.watch(restTimerProvider);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.backgroundSecondary,
        border: const Border(
          bottom: BorderSide(color: AppColors.backgroundTertiary),
        ),
      ),
      child: Column(
        children: [
          // Timer display
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.timer_outlined,
                color: AppColors.accentPrimary,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                Calculations.formatDuration(timerState.remainingSeconds),
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: timerState.progress,
              backgroundColor: AppColors.backgroundTertiary,
              valueColor: AlwaysStoppedAnimation<Color>(
                _getProgressColor(timerState.remainingSeconds),
              ),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 12),

          // Action buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _TimerButton(
                label: '+30s',
                onTap: () {
                  ref.read(restTimerProvider.notifier).addTime(30);
                  Haptics.light();
                },
              ),
              const SizedBox(width: 16),
              _TimerButton(
                label: 'Skip',
                isPrimary: true,
                onTap: () {
                  ref.read(restTimerProvider.notifier).skip();
                  Haptics.light();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getProgressColor(int remainingSeconds) {
    if (remainingSeconds <= 10) {
      return AppColors.accentWarning;
    }
    return AppColors.accentPrimary;
  }
}

class _TimerButton extends StatelessWidget {
  final String label;
  final bool isPrimary;
  final VoidCallback onTap;

  const _TimerButton({
    required this.label,
    this.isPrimary = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isPrimary
              ? AppColors.accentPrimary.withOpacity(0.2)
              : AppColors.backgroundTertiary,
          borderRadius: BorderRadius.circular(8),
          border: isPrimary
              ? Border.all(color: AppColors.accentPrimary)
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isPrimary ? AppColors.accentPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// Full-screen rest timer overlay (optional, for expanded view)
class RestTimerOverlay extends ConsumerWidget {
  const RestTimerOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timerState = ref.watch(restTimerProvider);

    return Container(
      color: AppColors.backgroundPrimary.withOpacity(0.95),
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'REPOS',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
                letterSpacing: 4,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              Calculations.formatDuration(timerState.remainingSeconds),
              style: const TextStyle(
                fontSize: 80,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 24),

            // Circular progress
            SizedBox(
              width: 200,
              height: 200,
              child: CircularProgressIndicator(
                value: timerState.progress,
                strokeWidth: 8,
                backgroundColor: AppColors.backgroundTertiary,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.accentPrimary,
                ),
              ),
            ),
            const SizedBox(height: 48),

            // Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _LargeTimerButton(
                  icon: Icons.add,
                  label: '+30s',
                  onTap: () {
                    ref.read(restTimerProvider.notifier).addTime(30);
                    Haptics.light();
                  },
                ),
                const SizedBox(width: 24),
                _LargeTimerButton(
                  icon: Icons.skip_next,
                  label: 'Skip',
                  isPrimary: true,
                  onTap: () {
                    ref.read(restTimerProvider.notifier).skip();
                    Haptics.light();
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LargeTimerButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isPrimary;
  final VoidCallback onTap;

  const _LargeTimerButton({
    required this.icon,
    required this.label,
    this.isPrimary = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        decoration: BoxDecoration(
          color: isPrimary
              ? AppColors.accentPrimary
              : AppColors.backgroundTertiary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isPrimary
                  ? AppColors.backgroundPrimary
                  : AppColors.textPrimary,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isPrimary
                    ? AppColors.backgroundPrimary
                    : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

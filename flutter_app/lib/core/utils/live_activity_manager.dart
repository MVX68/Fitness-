import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:live_activities/live_activities.dart';
import 'package:live_activities/models/live_activity_state.dart';

/// Manages iOS Live Activities for the rest timer
/// Displays timer in Dynamic Island and Lock Screen
class LiveActivityManager {
  static final LiveActivityManager _instance = LiveActivityManager._internal();
  factory LiveActivityManager() => _instance;
  LiveActivityManager._internal();

  final _liveActivitiesPlugin = LiveActivities();
  String? _currentActivityId;
  StreamSubscription? _activityStatusSubscription;

  /// Initialize Live Activities
  Future<void> init() async {
    if (!Platform.isIOS) return;

    try {
      await _liveActivitiesPlugin.init(appGroupId: 'group.com.ironlog.app');

      // Listen for activity state changes
      _activityStatusSubscription = _liveActivitiesPlugin
          .activityStateStream
          .listen(_handleActivityStateChange);

      debugPrint('[LiveActivity] Initialized successfully');
    } catch (e) {
      debugPrint('[LiveActivity] Init error: $e');
    }
  }

  /// Check if Live Activities are supported
  Future<bool> areActivitiesEnabled() async {
    if (!Platform.isIOS) return false;
    return await _liveActivitiesPlugin.areActivitiesEnabled();
  }

  /// Start a new rest timer Live Activity
  Future<void> startRestTimer({
    required int totalSeconds,
    required int remainingSeconds,
    required String exerciseName,
    required int setNumber,
  }) async {
    if (!Platform.isIOS) return;

    try {
      // End any existing activity
      await endActivity();

      // Create activity data
      final activityData = {
        'remainingSeconds': remainingSeconds,
        'totalSeconds': totalSeconds,
        'exerciseName': exerciseName,
        'setNumber': setNumber,
        'startTime': DateTime.now().millisecondsSinceEpoch,
      };

      // Start the live activity
      _currentActivityId = await _liveActivitiesPlugin.createActivity(
        activityData,
        removeWhenAppIsKilled: true,
      );

      debugPrint('[LiveActivity] Started with ID: $_currentActivityId');
    } catch (e) {
      debugPrint('[LiveActivity] Start error: $e');
    }
  }

  /// Update the rest timer Live Activity
  Future<void> updateRestTimer({
    required int remainingSeconds,
    required int totalSeconds,
    String? exerciseName,
    int? setNumber,
  }) async {
    if (!Platform.isIOS || _currentActivityId == null) return;

    try {
      final activityData = {
        'remainingSeconds': remainingSeconds,
        'totalSeconds': totalSeconds,
        if (exerciseName != null) 'exerciseName': exerciseName,
        if (setNumber != null) 'setNumber': setNumber,
      };

      await _liveActivitiesPlugin.updateActivity(
        _currentActivityId!,
        activityData,
      );
    } catch (e) {
      debugPrint('[LiveActivity] Update error: $e');
    }
  }

  /// End the current Live Activity
  Future<void> endActivity() async {
    if (!Platform.isIOS) return;

    try {
      if (_currentActivityId != null) {
        await _liveActivitiesPlugin.endActivity(_currentActivityId!);
        debugPrint('[LiveActivity] Ended: $_currentActivityId');
        _currentActivityId = null;
      }
    } catch (e) {
      debugPrint('[LiveActivity] End error: $e');
    }
  }

  /// End all activities
  Future<void> endAllActivities() async {
    if (!Platform.isIOS) return;

    try {
      await _liveActivitiesPlugin.endAllActivities();
      _currentActivityId = null;
      debugPrint('[LiveActivity] Ended all activities');
    } catch (e) {
      debugPrint('[LiveActivity] End all error: $e');
    }
  }

  /// Handle activity state changes
  void _handleActivityStateChange(ActivityState state) {
    debugPrint('[LiveActivity] State changed: $state');

    switch (state) {
      case ActivityState.active:
        debugPrint('[LiveActivity] Activity is active');
        break;
      case ActivityState.ended:
        _currentActivityId = null;
        debugPrint('[LiveActivity] Activity ended');
        break;
      case ActivityState.dismissed:
        _currentActivityId = null;
        debugPrint('[LiveActivity] Activity dismissed by user');
        break;
      case ActivityState.stale:
        debugPrint('[LiveActivity] Activity became stale');
        break;
      default:
        break;
    }
  }

  /// Check if there's an active activity
  bool get hasActiveActivity => _currentActivityId != null;

  /// Dispose resources
  void dispose() {
    _activityStatusSubscription?.cancel();
  }
}

/// Singleton accessor
final liveActivityManager = LiveActivityManager();

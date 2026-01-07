//
//  RestTimerLiveActivity.swift
//  IronLogWidgets
//
//  Live Activity for Rest Timer - Dynamic Island & Lock Screen
//

import ActivityKit
import WidgetKit
import SwiftUI

// MARK: - Activity Attributes

struct RestTimerAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var remainingSeconds: Int
        var totalSeconds: Int
        var exerciseName: String
        var setNumber: Int
    }

    var startTime: Date
}

// MARK: - Live Activity Widget

struct RestTimerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestTimerAttributes.self) { context in
            // Lock Screen / Banner UI
            LockScreenView(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded Dynamic Island
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 4) {
                        Image(systemName: "timer")
                            .foregroundColor(.green)
                        Text("Repos")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                DynamicIslandExpandedRegion(.trailing) {
                    Text("Série \(context.state.setNumber)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 4) {
                        Text(formatTime(context.state.remainingSeconds))
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(.white)

                        ProgressView(
                            value: Double(context.state.totalSeconds - context.state.remainingSeconds),
                            total: Double(context.state.totalSeconds)
                        )
                        .tint(.green)
                        .scaleEffect(x: 1, y: 2, anchor: .center)
                    }
                }

                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.exerciseName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            } compactLeading: {
                // Compact leading (left pill)
                Image(systemName: "timer")
                    .foregroundColor(.green)
            } compactTrailing: {
                // Compact trailing (right pill)
                Text(formatTimeCompact(context.state.remainingSeconds))
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(context.state.remainingSeconds <= 10 ? .orange : .green)
            } minimal: {
                // Minimal (when multiple activities)
                Text(formatTimeMinimal(context.state.remainingSeconds))
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.green)
            }
        }
    }

    // MARK: - Time Formatting

    private func formatTime(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%d:%02d", mins, secs)
    }

    private func formatTimeCompact(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%d:%02d", mins, secs)
    }

    private func formatTimeMinimal(_ seconds: Int) -> String {
        if seconds >= 60 {
            return "\(seconds / 60)m"
        }
        return "\(seconds)"
    }
}

// MARK: - Lock Screen View

struct LockScreenView: View {
    let context: ActivityViewContext<RestTimerAttributes>

    var body: some View {
        HStack(spacing: 16) {
            // Timer icon
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.2))
                    .frame(width: 50, height: 50)

                Image(systemName: "timer")
                    .font(.title2)
                    .foregroundColor(.green)
            }

            // Timer info
            VStack(alignment: .leading, spacing: 4) {
                Text("Repos - Série \(context.state.setNumber)")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text(formatTime(context.state.remainingSeconds))
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.white)

                Text(context.state.exerciseName)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            // Progress ring
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.3), lineWidth: 6)
                    .frame(width: 50, height: 50)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(progressColor, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .frame(width: 50, height: 50)
                    .rotationEffect(.degrees(-90))
            }
        }
        .padding()
        .background(Color.black.opacity(0.8))
    }

    private var progress: Double {
        let total = Double(context.state.totalSeconds)
        let remaining = Double(context.state.remainingSeconds)
        return total > 0 ? (total - remaining) / total : 0
    }

    private var progressColor: Color {
        context.state.remainingSeconds <= 10 ? .orange : .green
    }

    private func formatTime(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - Widget Bundle

@main
struct IronLogWidgetsBundle: WidgetBundle {
    var body: some Widget {
        RestTimerLiveActivity()
    }
}

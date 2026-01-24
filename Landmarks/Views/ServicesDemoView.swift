//
//  ServicesDemoView.swift
//  Landmarks
//
//  Demonstrates how services work - test loading states, errors, and analytics.
//

import SwiftUI

struct ServicesDemoView: View {
    @Environment(\.landmarkService) private var landmarkService
    @Environment(\.analyticsService) private var analytics

    private var store: LandmarkStore { landmarkService.store }

    @State private var analyticsLog: [String] = []
    @State private var showingServicePicker = false
    @State private var simulateError = false

    var body: some View {
        List {
            // Current State Section
            Section("Landmark Store State") {
                stateRow("Status", value: stateDescription)
                stateRow("Landmarks Loaded", value: "\(store.landmarks.count)")
                stateRow("Featured Count", value: "\(store.featuredLandmarks.count)")

                if let error = store.loadingState.error {
                    stateRow("Error", value: error.localizedDescription)
                        .foregroundStyle(.red)
                }
            }

            // Actions Section
            Section("Test Service Actions") {
                Button {
                    Task {
                        await analytics.track(AnalyticsEvent(
                            name: "manual_fetch_triggered",
                            parameters: ["source": "ServicesDemoView"]
                        ))
                        logAnalytics("Tracked: manual_fetch_triggered")
                        try? await landmarkService.fetchLandmarks()
                    }
                } label: {
                    Label("Fetch Landmarks", systemImage: "arrow.clockwise")
                }
                .disabled(store.loadingState.isLoading)

                Button {
                    Task {
                        await analytics.trackScreenView("ServicesDemoView")
                        logAnalytics("Screen view: ServicesDemoView")
                    }
                } label: {
                    Label("Track Screen View", systemImage: "eye")
                }

                Button {
                    Task {
                        await analytics.identify("demo-user-123")
                        logAnalytics("Identified: demo-user-123")
                    }
                } label: {
                    Label("Identify User", systemImage: "person.fill.checkmark")
                }

                Button {
                    Task {
                        await analytics.track(AnalyticsEvent(
                            name: "button_tapped",
                            parameters: [
                                "button_name": "test_event",
                                "timestamp": ISO8601DateFormatter().string(from: Date())
                            ]
                        ))
                        logAnalytics("Tracked: button_tapped")
                    }
                } label: {
                    Label("Track Custom Event", systemImage: "chart.bar")
                }
            }

            // Analytics Log Section
            Section("Analytics Log") {
                if analyticsLog.isEmpty {
                    Text("No events logged yet")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(analyticsLog.reversed(), id: \.self) { entry in
                        Text(entry)
                            .font(.caption)
                            .fontDesign(.monospaced)
                    }
                }

                if !analyticsLog.isEmpty {
                    Button("Clear Log", role: .destructive) {
                        analyticsLog.removeAll()
                    }
                }
            }

            // Info Section
            Section {
                Text("This view demonstrates the dependency injection pattern. Services are injected via SwiftUI's environment and can be swapped for different implementations (live, mock, preview).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("About")
            }
        }
        .navigationTitle("Services Demo")
        .task {
            await analytics.trackScreenView("ServicesDemoView")
            logAnalytics("Screen view: ServicesDemoView (on appear)")
        }
    }

    private var stateDescription: String {
        switch store.loadingState {
        case .idle: return "Idle"
        case .loading: return "Loading..."
        case .loaded: return "Loaded"
        case .failed: return "Failed"
        }
    }

    private func stateRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontDesign(.monospaced)
        }
    }

    private func logAnalytics(_ message: String) {
        let timestamp = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        analyticsLog.append("[\(timestamp)] \(message)")
    }
}

#Preview {
    NavigationStack {
        ServicesDemoView()
    }
    .services(.preview)
}

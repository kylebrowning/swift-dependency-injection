//
//  LandmarkService.swift
//  Landmarks
//
//  Closure-based service for landmark operations.
//  No protocols needed - just a struct with closure properties.
//

import Foundation

// MARK: - Landmark Service

struct LandmarkService: Sendable {
    /// The observable store that views watch directly.
    let store: LandmarkStore

    /// Fetch all landmarks from the API.
    var fetchLandmarks: @Sendable () async throws -> Void

    /// Fetch a single landmark by ID.
    var fetchLandmark: @Sendable (String) async throws -> Landmark?

    /// Fetch landmarks for a specific category.
    var fetchLandmarksByCategory: @Sendable (Category) async throws -> [Landmark]
}

// MARK: - Live Implementation

extension LandmarkService {
    static func live(
        client: NetworkClient,
        baseURL: URL
    ) -> LandmarkService {
        let store = LandmarkStore()

        return LandmarkService(
            store: store,
            fetchLandmarks: {
                await store.setLoading()

                do {
                    let url = baseURL.appendingPathComponent("landmarks")
                    let response = try await client.fetch(LandmarkListApiResponse.self, from: url)
                    let landmarks = response.items.compactMap(\.domainModel)
                    await store.setLandmarks(landmarks)
                } catch {
                    await store.setError(error)
                    throw error
                }
            },
            fetchLandmark: { id in
                let url = baseURL.appendingPathComponent("landmarks/\(id)")
                let response = try await client.fetch(LandmarkApiModel.self, from: url)
                return response.domainModel
            },
            fetchLandmarksByCategory: { category in
                let url = baseURL.appendingPathComponent("landmarks/category/\(category.rawValue.lowercased())")
                let response = try await client.fetch(LandmarkListApiResponse.self, from: url)
                return response.items.compactMap(\.domainModel)
            }
        )
    }
}

// MARK: - Mock Implementation

extension LandmarkService {
    static var mock: LandmarkService {
        let store = LandmarkStore()

        return LandmarkService(
            store: store,
            fetchLandmarks: {
                await store.setLoading()

                // Simulate network delay
                try await Task.sleep(for: .milliseconds(500))

                let landmarks = LandmarkApiModel.mockApiResponse.compactMap(\.domainModel)
                await store.setLandmarks(landmarks)
            },
            fetchLandmark: { id in
                try await Task.sleep(for: .milliseconds(200))
                return LandmarkApiModel.mockApiResponse
                    .first { $0.id == id }?
                    .domainModel
            },
            fetchLandmarksByCategory: { category in
                try await Task.sleep(for: .milliseconds(300))
                return LandmarkApiModel.mockApiResponse
                    .compactMap(\.domainModel)
                    .filter { $0.category == category }
            }
        )
    }
}

// MARK: - Preview/Test Implementation

extension LandmarkService {
    /// Immediately loaded with sample data - perfect for previews.
    static var preview: LandmarkService {
        let store = LandmarkStore()
        let landmarks = LandmarkApiModel.mockApiResponse.compactMap(\.domainModel)

        // Pre-populate the store
        Task { @MainActor in
            store.setLandmarks(landmarks)
        }

        return LandmarkService(
            store: store,
            fetchLandmarks: {
                // Already loaded, do nothing
            },
            fetchLandmark: { id in
                landmarks.first { $0.id.uuidString == id }
            },
            fetchLandmarksByCategory: { category in
                landmarks.filter { $0.category == category }
            }
        )
    }

    /// Unimplemented - crashes if called. Use for testing to catch unexpected calls.
    static var unimplemented: LandmarkService {
        let store = LandmarkStore()

        return LandmarkService(
            store: store,
            fetchLandmarks: {
                fatalError("fetchLandmarks not implemented")
            },
            fetchLandmark: { _ in
                fatalError("fetchLandmark not implemented")
            },
            fetchLandmarksByCategory: { _ in
                fatalError("fetchLandmarksByCategory not implemented")
            }
        )
    }
}

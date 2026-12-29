import Foundation
import UIKit

final class TrailStore: ObservableObject {
    @Published private(set) var completedIDs: Set<String> = []
    @Published private(set) var completedAt: [String: Date] = [:]
    @Published private(set) var photos: [String: UIImage] = [:]

    private let stateURL: URL
    private let photosDirectory: URL

    private struct Snapshot: Codable {
        var completedIDs: [String]
        var completedAt: [String: Date]
    }

    init(directory: URL? = nil) {
        let base = directory ?? (FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first ?? FileManager.default.temporaryDirectory)
        self.stateURL = base.appendingPathComponent("trail-state.json")
        self.photosDirectory = base.appendingPathComponent("PostcardPhotos", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: photosDirectory, withIntermediateDirectories: true)
        load()
    }

    // MARK: - Read

    func isCompleted(_ stop: TrailStop) -> Bool {
        completedIDs.contains(stop.id)
    }

    func photo(for stop: TrailStop) -> UIImage? {
        photos[stop.id]
    }

    func firstUncompletedIndex(in trail: Trail) -> Int? {
        trail.stops.firstIndex { !completedIDs.contains($0.id) }
    }

    func completedCount(in trail: Trail) -> Int {
        trail.stops.filter { completedIDs.contains($0.id) }.count
    }

    // MARK: - Write

    @discardableResult
    func complete(_ stop: TrailStop, with image: UIImage) -> Bool {
        let storedImage = image.scaledToMaxDimension(1600)
        guard let data = storedImage.jpegData(compressionQuality: 0.88) else { return false }
        do {
            try data.write(to: photoURL(for: stop.id), options: .atomic)
        } catch {
            return false
        }
        photos[stop.id] = storedImage
        completedIDs.insert(stop.id)
        completedAt[stop.id] = Date()
        save()
        return true
    }

    func reset() {
        completedIDs = []
        completedAt = [:]
        photos = [:]
        try? FileManager.default.removeItem(at: stateURL)
        try? FileManager.default.removeItem(at: photosDirectory)
        try? FileManager.default.createDirectory(at: photosDirectory, withIntermediateDirectories: true)
    }

    // MARK: - Persistence

    private func load() {
        guard let data = try? Data(contentsOf: stateURL),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        completedIDs = Set(snapshot.completedIDs)
        completedAt = snapshot.completedAt
        for id in completedIDs {
            if let image = UIImage(contentsOfFile: photoURL(for: id).path) {
                photos[id] = image
            }
        }
    }

    private func save() {
        let snapshot = Snapshot(completedIDs: Array(completedIDs), completedAt: completedAt)
        if let data = try? JSONEncoder().encode(snapshot) {
            try? data.write(to: stateURL, options: .atomic)
        }
    }

    private func photoURL(for stopID: String) -> URL {
        photosDirectory.appendingPathComponent("\(stopID).jpg")
    }
}

extension UIImage {
    func scaledToMaxDimension(_ dimension: CGFloat) -> UIImage {
        let longestSide = max(size.width, size.height)
        guard longestSide > dimension, longestSide > 0 else { return self }
        let scale = dimension / longestSide
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: newSize, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}

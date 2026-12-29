import XCTest
import SwiftUI
import UIKit
@testable import PostcardHunt

@MainActor
final class ShareCardTests: XCTestCase {
    private func tile(_ color: UIColor) -> UIImage {
        let size = CGSize(width: 200, height: 200)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            color.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
    }

    func testShareCardRendersAtPosterSize() throws {
        let photos = [
            "apliu": tile(.systemOrange),
            "peihomarket": tile(.systemTeal),
            "yuchau": tile(.systemYellow)
        ]
        let card = ShareCardView(
            trail: BundledContent.trails[0],
            photos: photos,
            completedCount: 3,
            dateText: "28 December 2026"
        )

        let renderer = ImageRenderer(content: card)
        renderer.scale = 1
        renderer.proposedSize = ProposedViewSize(width: 1080, height: 1350)

        let image = try XCTUnwrap(renderer.uiImage, "ImageRenderer returned no image")
        XCTAssertEqual(image.size.width, 1080)
        XCTAssertEqual(image.size.height, 1350)

        let attachment = XCTAttachment(image: image)
        attachment.name = "share-card"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

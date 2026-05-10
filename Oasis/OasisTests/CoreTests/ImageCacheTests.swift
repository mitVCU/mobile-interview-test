import XCTest
import UIKit
@testable import Oasis

final class ImageCacheTests: XCTestCase {

    private var sut: ImageCache!

    override func setUp() {
        super.setUp()
        sut = ImageCache()
    }

    override func tearDown() {
        sut.removeAll()
        sut = nil
        super.tearDown()
    }

    func test_storesAndRetrievesImage() {
        let image = UIImage(systemName: "star")!

        sut.store(image, forKey: "key1")

        XCTAssertNotNil(sut.retrieve(forKey: "key1"))
    }

    func test_retrieve_returnsNilForUnknownKey() {
        XCTAssertNil(sut.retrieve(forKey: "missing"))
    }

    func test_retrieve_returnsLastStoredValueForSameKey() {
        let first = UIImage(systemName: "star")!
        let second = UIImage(systemName: "moon")!

        sut.store(first, forKey: "k")
        sut.store(second, forKey: "k")

        XCTAssertEqual(sut.retrieve(forKey: "k"), second)
    }

    func test_storesIndependentValuesPerKey() {
        let star = UIImage(systemName: "star")!
        let moon = UIImage(systemName: "moon")!

        sut.store(star, forKey: "star")
        sut.store(moon, forKey: "moon")

        XCTAssertEqual(sut.retrieve(forKey: "star"), star)
        XCTAssertEqual(sut.retrieve(forKey: "moon"), moon)
    }

    func test_removeAll_evictsEverything() {
        sut.store(UIImage(systemName: "star")!, forKey: "k")
        sut.removeAll()
        XCTAssertNil(sut.retrieve(forKey: "k"))
    }

    func test_evictsOnMemoryWarning() {
        sut.store(UIImage(systemName: "star")!, forKey: "k")

        NotificationCenter.default.post(
            name: UIApplication.didReceiveMemoryWarningNotification,
            object: nil
        )

        XCTAssertNil(sut.retrieve(forKey: "k"))
    }
}

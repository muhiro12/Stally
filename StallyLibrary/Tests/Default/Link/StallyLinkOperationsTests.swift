//
//  StallyLinkOperationsTests.swift
//  StallyLibraryTests
//
//  Created by Codex on 2026/06/26.
//

import Foundation
import StallyLibrary
import Testing

struct StallyLinkOperationsTests {
    @Test(arguments: [
        (StallyLinkDestination.library, "stally://library"),
        (.archive, "stally://archive"),
        (.importExport, "stally://import-export"),
        (.createItem, "stally://create-item")
    ])
    func `builds and opens the first release destination URLs`(
        destination: StallyLinkDestination,
        absoluteString: String
    ) throws {
        let savedURL = try #require(URL(string: absoluteString))

        let sharedURL = StallyLinkOperations.url(for: .destination(destination))
        #expect(sharedURL.absoluteString == "https://muhiro12.github.io/Stally/" + destination.rawValue)
        #expect(StallyLinkOperations.parse(savedURL) == .supported(.destination(destination)))
    }

    @Test
    func `builds and parses item links`() throws {
        let itemID = try #require(UUID(uuidString: "12345678-1234-1234-1234-123456789ABC"))
        let url = StallyLinkOperations.url(for: .item(itemID))

        #expect(url.absoluteString == "https://muhiro12.github.io/Stally/item/12345678-1234-1234-1234-123456789ABC")
        #expect(StallyLinkOperations.parse(url) == .supported(.item(itemID)))
    }

    @Test(arguments: ["stally://item", "https://muhiro12.github.io/Stally/item"])
    func itemRoutesRequireOneUUIDPathSegment(base: String) throws {
        let itemID = UUID()
        let uuid = itemID.uuidString
        let valid = try #require(URL(string: base + "/" + uuid))
        #expect(StallyLinkOperations.parse(valid) == .supported(.item(itemID)))
        for suffix in ["", "?id=\(uuid)", "/invalid", "/\(uuid)/extra", "/\(uuid)?id=\(uuid)"] {
            let url = try #require(URL(string: base + suffix))
            #expect(StallyLinkOperations.parse(url) == .unsupported)
        }
    }

    @Test(arguments: [
        "https://muhiro12.github.io/Cookle/library", "https://example.com/Stally/library",
        "https://muhiro12.github.io/library", "http://muhiro12.github.io/Stally/library",
        "stally://unknown", "stally://library/extra"
    ])
    func `unsupported links are explicit`(_ text: String) throws {
        let url = try #require(URL(string: text))
        #expect(StallyLinkOperations.parse(url) == .unsupported)
    }
}

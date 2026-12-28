//
//  ZStoreTests.swift
//  AltTests
//

import XCTest
@testable import SideStore

final class ZStoreTests: XCTestCase
{
    // MARK: UDID
    
    private let a19 = "00008150-0000000000000001"
    private let otherA19 = "00008150-0000000000000002"
    private let a17 = "00008130-0000000000000003"
    private let m1 = "00008103-0000000000000004"
    private let a12 = "00008020-0000000000000005"
    private let a12x = "00008027-0000000000000006"
    private let old = String(repeating: "a", count: 40)
    private let otherOld = String(repeating: "b", count: 40)
    
    private func possibleUDIDs(_ udids: [String], chip: String) -> [String]
    {
        let kernelVersion = "Darwin Kernel Version 27.0.0: Thu Aug 13 21:41:35 PDT 2026; root:xnu-13432.2.10~2/RELEASE_ARM64_" + chip
        return UIDevice.possibleUDIDs(in: udids, kernelVersion: kernelVersion)
    }
    
    func testSingleUDIDDoesNotNeedMatchingChip()
    {
        XCTAssertEqual(possibleUDIDs([a19], chip: "T8150"), [a19])
        XCTAssertEqual(possibleUDIDs([old], chip: "T8015"), [old])
        XCTAssertEqual(possibleUDIDs([], chip: "T8150"), [])
    }
    
    func testUDIDMatchesChip()
    {
        XCTAssertEqual(possibleUDIDs([old, a17, a19, m1], chip: "T8150"), [a19])
        XCTAssertEqual(possibleUDIDs([a19, m1, old], chip: "T8103"), [m1])
        XCTAssertEqual(possibleUDIDs([a12, a12x], chip: "T8027"), [a12x])
        XCTAssertEqual(possibleUDIDs([a12, a12x, old], chip: "T8020"), [a12])
    }
    
    func testUDIDOfDevicesOlderThanA12()
    {
        XCTAssertEqual(possibleUDIDs([a19, old], chip: "T8015"), [old])
        XCTAssertEqual(possibleUDIDs([a19, old], chip: "S8000"), [old])
    }
    
    func testAmbiguousUDIDIsNotGuessed()
    {
        XCTAssertEqual(possibleUDIDs([a19, otherA19, a17], chip: "T8150"), [a19, otherA19])
        XCTAssertEqual(possibleUDIDs([old, otherOld, a19], chip: "T8010"), [old, otherOld])
        XCTAssertEqual(possibleUDIDs([a19, old], chip: "T8140"), [])
        XCTAssertEqual(possibleUDIDs([a19, old], chip: "VMAPPLE"), [])
    }
    
    // MARK: LiveContainer
    
    /// Reads the link the same way as LiveContainer's openWebView(urlString:) and installFromPlist(urlStr:).
    func testLiveContainerCanReadInstallURL() async throws
    {
        let downloadURLs = [
            "https://example.com/App.ipa",
            "https://example.com/download?id=1&name=My%20App+Beta&sig=a%2Fb%3D%3D#top",
            "https://example.com/" + String(repeating: "long/", count: 200) + "ÿ>>>???.ipa".addingPercentEncoding(withAllowedCharacters: .urlPathAllowed)!
        ]
        
        for downloadURL in downloadURLs
        {
            let link = try LiveContainer.installURL(for: XCTUnwrap(URL(string: downloadURL))).absoluteString
            XCTAssertTrue(link.lowercased().hasPrefix("itms-services://"))
            XCTAssertEqual(URLComponents(string: link)?.scheme, "itms-services")
            
            let manifestLink = try XCTUnwrap(URLComponents(string: link)?.queryItems?.first { $0.name == "url" }?.value)
            let (data, _) = try await URLSession.shared.data(from: XCTUnwrap(URL(string: manifestLink)))
            
            let manifest = try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
            let assets = try XCTUnwrap((manifest["items"] as? [[String: Any]])?.first?["assets"] as? [[String: Any]])
            let asset = try XCTUnwrap(assets.first { $0["kind"] as? String == "software-package" })
            XCTAssertEqual(asset["url"] as? String, downloadURL)
        }
    }
    
    // MARK: Updates
    
    func testReleaseVersions() throws
    {
        let json = #"{"tag_name": "v1.10", "html_url": "https://github.com/RazvanO2/zStore/releases/tag/v1.10", "draft": false}"#
        let release = try JSONDecoder().decode(ZStoreRelease.self, from: Data(json.utf8))
        
        XCTAssertEqual(release.version, "1.10")
        XCTAssertTrue(release.isNewer(than: "1.9"))
        XCTAssertFalse(release.isNewer(than: "1.10"))
        XCTAssertFalse(release.isNewer(than: "1.11"))
        XCTAssertFalse(release.isNewer(than: "2.0"))
    }
    
    // MARK: Diagnostics
    
    func testDiagnosticsHidePersonalInformation()
    {
        let text = """
        Could not refresh com.kdt.livecontainer.ABCDE12345 for Jane Appleseed (Personal Team).
        jane.appleseed+dev@icloud.com, JANE@example.co.uk
        00008150-0012345678ABCDEF 00008150-0012345678abcdef \(old)
        AltServer “Jane’s Mac” dropped the connection. Code 1200.
        """
        
        let redactedText = Diagnostics.redact(text, secrets: ["Jane", "Appleseed", "Jane Appleseed (Personal Team)", "ABCDE12345", "Jane’s Mac", ""])
        
        XCTAssertEqual(redactedText, """
        Could not refresh com.kdt.livecontainer.[hidden] for [hidden].
        [hidden], [hidden]
        [hidden] [hidden] [hidden]
        AltServer “[hidden]” dropped the connection. Code 1200.
        """)
    }
}

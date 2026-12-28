//
//  LiveContainer.swift
//  AltStore
//

import UIKit

import AltStoreCore
import AltSign

/// Talks to the LiveContainer app that zStore is embedded in.
/// Its classes aren't available at compile time, so we look them up by name.
enum LiveContainer
{
    /// LiveContainer signs its apps with our certificate, so provide it directly instead of requiring users to import it.
    static func share(_ certificate: ALTCertificate)
    {
        // LiveContainer redirects every UserDefaults suite we open into our own container, so we must use its existing instance.
        guard
            let liveContainerDefaults = (UserDefaults.self as AnyObject).perform(Selector(("lcSharedDefaults")))?.takeUnretainedValue() as? UserDefaults,
            let password = certificate.machineIdentifier,
            let data = certificate.encryptedP12Data(withPassword: password)
        else { return Logger.sideload.error("Failed to share signing certificate with LiveContainer.") }
        
        liveContainerDefaults.set(data, forKey: "LCCertificateData")
        liveContainerDefaults.set(password, forKey: "LCCertificatePassword")
        liveContainerDefaults.set(Date(), forKey: "LCCertificateUpdateDate")
    }
    
    /// Returns where LiveContainer can download the app, or `nil` if it can't install it.
    static func downloadURL(for app: AppProtocol) -> URL?
    {
        // Patreon apps can only be downloaded with the user's Patreon session, which LiveContainer doesn't have.
        guard Bundle.isEmbeddedInLiveContainer, let storeApp = app as? StoreApp, !storeApp.isPledgeRequired else { return nil }
        return storeApp.latestSupportedVersion?.downloadURL
    }
    
    /// Closes zStore and opens LiveContainer, which then downloads and installs the app.
    @MainActor
    static func install(from downloadURL: URL) throws
    {
        guard
            let utilities = NSClassFromString("LCSharedUtils") as AnyObject?,
            let client = (NSClassFromString("SideStoreClient") as AnyObject?)?.perform(Selector(("shared")))?.takeUnretainedValue(),
            let liveContainerDefaults = (UserDefaults.self as AnyObject).perform(Selector(("lcUserDefaults")))?.takeUnretainedValue() as? UserDefaults
        else { throw OperationError.openAppFailed(name: "LiveContainer") }
        
        let installURL = try self.installURL(for: downloadURL)
        
        // Otherwise LiveContainer would open us again instead of its own interface.
        liveContainerDefaults.set(false, forKey: "LCOpenSideStore")
        
        _ = utilities.perform(Selector(("setWebPageUrlForNextLaunch:")), with: installURL.absoluteString)
        _ = client.perform(Selector(("relaunchLC")))
    }
    
    /// LiveContainer ignores its own install links while one of its apps (like us) is running, and only accepts a web page for the next launch.
    /// It does treat "itms-services" web pages as installs though, so wrap the download in an inline manifest.
    static func installURL(for downloadURL: URL) throws -> URL
    {
        let manifest = ["items": [["assets": [["kind": "software-package", "url": downloadURL.absoluteString]]]]]
        let data = try PropertyListSerialization.data(fromPropertyList: manifest, format: .xml, options: 0)
        
        var components = URLComponents()
        components.scheme = "itms-services"
        components.host = ""
        components.queryItems = [
            URLQueryItem(name: "action", value: "download-manifest"),
            URLQueryItem(name: "url", value: "data:application/x-plist;base64," + data.base64EncodedString())
        ]
        
        guard let installURL = components.url else { throw URLError(.badURL) }
        return installURL
    }
}

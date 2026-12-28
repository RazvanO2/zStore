//
//  Diagnostics.swift
//  AltStore
//

import UIKit
import CoreData

import AltStoreCore
import AltSign

/// Text users can share when something goes wrong, without anything that identifies them or their device.
enum Diagnostics
{
    @MainActor
    static func report() -> String
    {
        let context = DatabaseManager.shared.viewContext
        let team = DatabaseManager.shared.activeTeam()
        let installedApp = InstalledApp.fetchAltStore(in: context)
        let servers = ServerManager.shared.discoveredServers
        
        let hostInfo = Bundle.activeBundle.infoDictionary ?? [:]
        let deviceIDs = ALTProvisioningProfile(url: Bundle.activeBundle.provisioningProfileURL)?.deviceIDs ?? []
        
        let udidStatus: String
        switch (UIDevice.possibleUDIDs(in: deviceIDs).count, UserDefaults.shared.deviceID)
        {
        case (1, _): udidStatus = "detected"
        case (_, .some): udidStatus = "chosen by user"
        case (_, .none): udidStatus = "unknown"
        }
        
        var lines = [
            "zStore \(Bundle.zStoreVersion ?? "?") (AltStore \(Bundle.main.object(forInfoDictionaryKey: "ALTVersion") ?? "?"))",
            "LiveContainer \(hostInfo["CFBundleVersion"] ?? "?") \(hostInfo["LCVersionInfo"] ?? "")",
            "iOS \(UIDevice.current.systemVersion), \(UIDevice.modelIdentifier)",
            "Account: \(team?.type.localizedDescription ?? "signed out")",
            "UDID: \(udidStatus), \(deviceIDs.count) in profile",
            "AltServers found: \(servers.count)",
        ]
        
        if let installedApp
        {
            let formatter = ISO8601DateFormatter()
            lines.append("Refreshed: \(formatter.string(from: installedApp.refreshedDate)), expires: \(formatter.string(from: installedApp.expirationDate))")
        }
        
        let fetchRequest = LoggedError.fetchRequest() as NSFetchRequest<LoggedError>
        fetchRequest.sortDescriptors = [NSSortDescriptor(keyPath: \LoggedError.date, ascending: false)]
        fetchRequest.fetchLimit = 5
        
        let loggedErrors = (try? context.fetch(fetchRequest)) ?? []
        lines.append("Recent errors: \(loggedErrors.isEmpty ? "none" : "")")
        lines += loggedErrors.map { "- \(ISO8601DateFormatter().string(from: $0.date)) \($0.error.localizedErrorCode): \($0.error.localizedDescription)" }
        
        let secrets = [team?.identifier, team?.name, team?.account.appleID, team?.account.firstName, team?.account.lastName] + servers.map(\.localizedName)
        return self.redact(lines.joined(separator: "\n"), secrets: secrets.compactMap { $0 })
    }
    
    static func redact(_ text: String, secrets: [String]) -> String
    {
        // Whole email addresses first, since they may contain other secrets. Then longest first for the same reason.
        let patterns = [
            #"[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}"#, // Email addresses
            #"\b([0-9A-F]{8}-[0-9A-F]{16}|[0-9A-F]{40})\b"#, // UDIDs
        ] + secrets
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            .sorted { $0.count > $1.count }
            .map { #"(?<!\w)"# + NSRegularExpression.escapedPattern(for: $0) + #"(?!\w)"# }
        
        return patterns.reduce(text) { (text, pattern) in
            text.replacingOccurrences(of: pattern, with: "[hidden]", options: [.regularExpression, .caseInsensitive])
        }
    }
}

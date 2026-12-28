//
//  FileManager+SharedDirectories.swift
//  AltStore
//
//  Created by Riley Testut on 5/14/20.
//  Copyright © 2020 Riley Testut. All rights reserved.
//

import Foundation

public extension FileManager
{
    var altstoreSharedDirectory: URL? {
        guard let appGroup = Bundle.main.altstoreAppGroup else { return nil }
        
        let sharedDirectoryURL = self.containerURL(forSecurityApplicationGroupIdentifier: appGroup)
        return sharedDirectoryURL
    }
    
    /// Directory for AltStore's database and cached apps.
    var altstoreDataDirectory: URL? {
        // LiveContainer's app group may still contain data from its embedded SideStore, which uses the same paths but an incompatible database.
        guard Bundle.isEmbeddedInLiveContainer else { return self.altstoreSharedDirectory }
        return self.altstoreSharedDirectory?.appendingPathComponent("AltStore", isDirectory: true)
    }
    
    var appBackupsDirectory: URL? {
        let appBackupsDirectory = self.altstoreSharedDirectory?.appendingPathComponent("Backups", isDirectory: true)
        return appBackupsDirectory
    }
    
    func backupDirectoryURL(for app: InstalledApp) -> URL?
    {
        let backupDirectoryURL = self.appBackupsDirectory?.appendingPathComponent(app.bundleIdentifier, isDirectory: true)
        return backupDirectoryURL
    }
}

//
//  Bundle+AltStore.swift
//  AltStore
//
//  Created by Riley Testut on 5/30/19.
//  Copyright © 2019 Riley Testut. All rights reserved.
//

import Foundation

public extension Bundle
{
    struct Info
    {
        public static let deviceID = "ALTDeviceID"
        public static let serverID = "ALTServerID"
        public static let certificateID = "ALTCertificateID"
        public static let appGroups = "ALTAppGroups"
        public static let altBundleID = "ALTBundleIdentifier"
        
        public static let urlTypes = "CFBundleURLTypes"
        public static let exportedUTIs = "UTExportedTypeDeclarations"
        public static let backgroundModes = "UIBackgroundModes"
        public static let backgroundTaskIDs = "BGTaskSchedulerPermittedIdentifiers"
        
        public static let untetherURL = "ALTFugu14UntetherURL"
        public static let untetherRequired = "ALTFugu14UntetherRequired"
        public static let untetherMinimumiOSVersion = "ALTFugu14UntetherMinimumVersion"
        public static let untetherMaximumiOSVersion = "ALTFugu14UntetherMaximumVersion"
    }
}

public extension Bundle
{
    var infoPlistURL: URL {
        let infoPlistURL = self.bundleURL.appendingPathComponent("Info.plist")
        return infoPlistURL
    }
    
    var provisioningProfileURL: URL {
        let provisioningProfileURL = self.bundleURL.appendingPathComponent("embedded.mobileprovision")
        return provisioningProfileURL
    }
    
    var certificateURL: URL {
        let certificateURL = self.bundleURL.appendingPathComponent("ALTCertificate.p12")
        return certificateURL
    }

    var altstorePlistURL: URL {
        let altstorePlistURL = self.bundleURL.appendingPathComponent("AltStore.plist")
        return altstorePlistURL
    }
}

public extension Bundle
{
    // LiveContainer swizzles these four members when it runs AltStore from inside its own bundle (SideStoreSupport/SideStoreHooks.m),
    // so their names must match the ones it expects.
    
    /// The app that's installed on the device: LiveContainer when AltStore is embedded, otherwise AltStore itself.
    @objc dynamic class var activeBundle: Bundle { .main }
    
    /// Original (i.e. not resigned) bundle identifier of `activeBundle`.
    @objc dynamic class var appbundleIdentifier: String { "com.rileytestut.AltStore" }
    
    @objc dynamic class var baseAltStoreAppGroupID: String { "group.com.rileytestut.AltStore" }
    
    @objc dynamic var altstoreAppGroup: String? {
        let appGroup = self.appGroups.first { $0.contains(Bundle.baseAltStoreAppGroupID) }
        return appGroup
    }
    
    class var isEmbeddedInLiveContainer: Bool {
        return self.activeBundle != .main
    }
    
    /// Returns a value added to Info.plist at install time.
    /// iloader adds values to the embedded AltStore bundle, but AltStore adds them to `activeBundle` whenever it re-signs itself, so prefer the latter.
    class func installedInfo(forKey key: String) -> String?
    {
        let value = self.activeBundle.object(forInfoDictionaryKey: key) ?? self.main.object(forInfoDictionaryKey: key)
        return value as? String
    }
    
    class var installedCertificateURL: URL {
        let certificateURL = self.activeBundle.certificateURL
        return FileManager.default.fileExists(atPath: certificateURL.path) ? certificateURL : self.main.certificateURL
    }
    
    var appGroups: [String] {
        return self.infoDictionary?[Bundle.Info.appGroups] as? [String] ?? []
    }
    
    var completeInfoDictionary: [String : Any]? {
        let infoPlistURL = self.infoPlistURL
        return NSDictionary(contentsOf: infoPlistURL) as? [String : Any]
    }
}

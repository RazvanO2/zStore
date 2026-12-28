//
//  UIDevice+UDID.swift
//  AltStore
//

import UIKit

extension UIDevice
{
    /// Returns the UDIDs that could belong to the device we're running on. If there's only one, it's ours.
    ///
    /// iOS doesn't let apps read the UDID, but since A12 it starts with the chip ID (e.g. 00008150-…),
    /// which is also how the kernel version ends (e.g. …/RELEASE_ARM64_T8150). Older devices' UDIDs have no dash.
    class func possibleUDIDs(in udids: [String], kernelVersion: String = UIDevice.kernelVersion) -> [String]
    {
        guard udids.count > 1 else { return udids }
        
        let chipID = kernelVersion.suffix(4)
        return udids.filter { $0.hasPrefix("0000\(chipID)-") || (chipID < "8020" && !$0.contains("-")) }
    }
    
    class var kernelVersion: String {
        var systemInfo = utsname()
        uname(&systemInfo)
        return withUnsafeBytes(of: systemInfo.version) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
    }
    
    /// Model identifier, e.g. iPhone18,2.
    class var modelIdentifier: String {
        var systemInfo = utsname()
        uname(&systemInfo)
        return withUnsafeBytes(of: systemInfo.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
    }
}

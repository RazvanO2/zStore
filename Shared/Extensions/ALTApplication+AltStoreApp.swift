//
//  ALTApplication+AltStoreApp.swift
//  AltStore
//
//  Created by Riley Testut on 11/11/20.
//  Copyright © 2020 Riley Testut. All rights reserved.
//

import AltSign

extension ALTApplication
{
    static let altstoreBundleID = Bundle.appbundleIdentifier
    
    var isAltStoreApp: Bool {
        // Match whole components so LiveContainer's additional copies (e.g. com.kdt.livecontainer2) aren't mistaken for the one we're embedded in.
        let isAltStoreApp = (self.bundleIdentifier + ".").contains(ALTApplication.altstoreBundleID + ".")
        return isAltStoreApp
    }
}

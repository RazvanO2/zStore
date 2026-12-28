//
//  ZStoreRelease.swift
//  AltStore
//

import Foundation

extension Bundle
{
    class var zStoreVersion: String? {
        return self.main.object(forInfoDictionaryKey: "ZSVersion") as? String
    }
}

struct ZStoreRelease: Decodable
{
    var tagName: String
    var htmlURL: URL
    
    private enum CodingKeys: String, CodingKey
    {
        case tagName = "tag_name"
        case htmlURL = "html_url"
    }
    
    var version: String {
        return self.tagName.hasPrefix("v") ? String(self.tagName.dropFirst()) : self.tagName
    }
    
    func isNewer(than version: String) -> Bool
    {
        return self.version.compare(version, options: .numeric) == .orderedDescending
    }
    
    static func fetchLatest() async throws -> ZStoreRelease
    {
        let url = URL(string: "https://api.github.com/repos/RazvanO2/zStore/releases/latest")!
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode(ZStoreRelease.self, from: data)
    }
}

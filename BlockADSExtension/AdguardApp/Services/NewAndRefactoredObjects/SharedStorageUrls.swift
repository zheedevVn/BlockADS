//
// This file is part of Adguard for iOS (https://github.com/AdguardTeam/AdguardForiOS).
// Copyright © Adguard Software Limited. All rights reserved.
//
// Adguard for iOS is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// Adguard for iOS is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with Adguard for iOS. If not, see <http://www.gnu.org/licenses/>.
//

import Foundation

protocol SharedStorageUrlsProtocol {
    /// Base path to the shared container directory.
    var sharedContainerUrl: URL { get }

    /// Path to the app's database file.
    var dbFolderUrl: URL { get }

    /// Path to the directory where filters' files are stored.
    var filtersFolderUrl: URL { get }

    /// Path to the directory where DNS filters' files are stored.
    var dnsFiltersFolderUrl: URL { get }

    /// Path to the directory where content blockers' JSONs are stored.
    var cbJsonsFolderUrl: URL { get }

    /// Path to the directory where WebExtension's files are stored.
    var webExtFolderUrl: URL { get }

    /// URL of the file where plain text advanced rules were stored before v4.5.11.
    /// In the current version we only make sure that this file is removed when advanced rules are saved.
    @available(*, deprecated, message: "Remove in v5.0")
    var advancedRulesFileUrl: URL { get }

    /// Path to the directory where statistics data is stored.
    var statisticsFolderUrl: URL { get }
}

/// This object contains all shared folders URLs
struct SharedStorageUrls: SharedStorageUrlsProtocol {
    let sharedContainerUrl: URL
    let dbFolderUrl: URL
    let filtersFolderUrl: URL
    let dnsFiltersFolderUrl: URL
    let cbJsonsFolderUrl: URL
    let webExtFolderUrl: URL
    let advancedRulesFileUrl: URL
    let statisticsFolderUrl: URL

    private static let sharedResourcesGroup = (Bundle.main.infoDictionary?["SharedResourcesGroup"] as? String) ?? "group.vn.blockads.ios"

    private static func resolveSharedContainerUrl() -> URL? {
        var candidates: [String] = [sharedResourcesGroup]

        let hostId = Bundle.main.hostAppBundleId
        let derivedGroup = "group.\(hostId)"
        if !candidates.contains(derivedGroup) {
            candidates.append(derivedGroup)
        }

        for groupId in mobileProvisionAppGroups() where !candidates.contains(groupId) {
            candidates.append(groupId)
        }

        for groupId in candidates {
            if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupId) {
                return url
            }
        }
        return nil
    }

    private static func mobileProvisionAppGroups() -> [String] {
        let bundleUrl = Bundle.main.bundleURL
        let paths = [
            bundleUrl.appendingPathComponent("embedded.mobileprovision"),
            bundleUrl.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("embedded.mobileprovision")
        ]
        for url in paths {
            guard let data = try? Data(contentsOf: url),
                  let raw = String(data: data, encoding: .isoLatin1),
                  let startRange = raw.range(of: "<?xml"),
                  let endRange = raw.range(of: "</plist>") else {
                continue
            }
            let plistString = String(raw[startRange.lowerBound..<endRange.upperBound])
            guard let plistData = plistString.data(using: .utf8),
                  let plist = try? PropertyListSerialization.propertyList(from: plistData, options: [], format: nil) as? [String: Any],
                  let entitlements = plist["Entitlements"] as? [String: Any],
                  let groups = entitlements["com.apple.security.application-groups"] as? [String] else {
                continue
            }
            return groups
        }
        return []
    }
}

extension SharedStorageUrls {
    init() {
        if let groupUrl = Self.resolveSharedContainerUrl() {
            self.sharedContainerUrl = groupUrl
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            let fallbackUrl = appSupport.appendingPathComponent("BlockADSGroup", isDirectory: true)
            try? FileManager.default.createDirectory(at: fallbackUrl, withIntermediateDirectories: true)
            self.sharedContainerUrl = fallbackUrl
        }
        self.dbFolderUrl = sharedContainerUrl.appendingPathComponent("db_files", isDirectory: true)
        self.filtersFolderUrl = sharedContainerUrl.appendingPathComponent("filters", isDirectory: true)
        self.dnsFiltersFolderUrl = sharedContainerUrl.appendingPathComponent("dns_filters", isDirectory: true)
        self.cbJsonsFolderUrl = sharedContainerUrl.appendingPathComponent("cb_jsons", isDirectory: true)
        self.webExtFolderUrl = sharedContainerUrl.appendingPathComponent("webext", isDirectory: true)
        self.advancedRulesFileUrl = cbJsonsFolderUrl.appendingPathComponent("advanced_rules.txt")
        self.statisticsFolderUrl = sharedContainerUrl.appendingPathComponent("dns_statistics", isDirectory: true)
    }
}

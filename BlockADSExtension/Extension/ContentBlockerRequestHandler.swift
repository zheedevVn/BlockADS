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

import SafariAdGuardSDK

class ContentBlockerRequestHandler: NSObject, NSExtensionRequestHandling {
    func beginRequest(with context: NSExtensionContext) {

        let resources = AESharedResources()

        // Init Logger
        ACLLogger.singleton().initLogger(resources.sharedAppLogsURL())
        ACLLogger.singleton().logLevel = resources.isDebugLogs ? ACLLDebugLevel : ACLLDefaultLevel

        // migrate settings if needed
        let migration = ContentBlockerMigrationService(resources: resources)
        migration.migrateIfNeeded()

        DDLogInfo("ActionRequestHandler start request")

        guard let cbBundleId = Bundle.main.bundleIdentifier else {
            DDLogError("ActionRequestHandler received nil bundle id")
            context.completeRequest(returningItems: nil, completionHandler: nil)
            return
        }

        let sharedStorageUrls: SharedStorageUrlsProtocol = SharedStorageUrls()

        let url: URL?

        do {
            let jsonProvider = try ContentBlockerJsonProvider(
                cbBundleId: cbBundleId,
                mainAppBundleId: Bundle.main.hostAppBundleId,
                jsonStorageUrl: sharedStorageUrls.cbJsonsFolderUrl,
                webExtFolderUrl: sharedStorageUrls.webExtFolderUrl,
                advancedRulesFileUrl: sharedStorageUrls.advancedRulesFileUrl,
                userDefaults: resources.sharedDefaults()
            )
            url = jsonProvider.jsonUrl
        } catch {
            DDLogError("ActionRequestHandler error getting JSON URL; Error: \(error)")
            context.completeRequest(returningItems: nil, completionHandler: nil)
            return
        }

        var resolvedUrl = url
        if resolvedUrl == nil || !FileManager.default.fileExists(atPath: resolvedUrl!.path) || ((try? Data(contentsOf: resolvedUrl!))?.isEmpty ?? true) {
            let fallbackUrl = FileManager.default.temporaryDirectory.appendingPathComponent("blockads_empty_cb.json")
            let emptyRule = "[{\"action\":{\"type\":\"ignore-previous-rules\"},\"trigger\":{\"url-filter\":\"^https://blockads-noop\\\\.invalid/\"}}]"
            try? emptyRule.write(to: fallbackUrl, atomically: true, encoding: .utf8)
            resolvedUrl = fallbackUrl
        }

        guard let finalUrl = resolvedUrl, let attachment = NSItemProvider(contentsOf: finalUrl) else {
            DDLogError("ActionRequestHandler Can't init attachment")
            context.completeRequest(returningItems: nil, completionHandler: nil)
            return
        }

        let item = NSExtensionItem()
        item.attachments = [attachment]

        DDLogInfo("ActionRequestHandler complete request")
        context.completeRequest(returningItems: [item], completionHandler: nil)
    }
}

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

extension UIApplication {

    static let adguardForwarderUrl = "https://dnsads.vercel.app"
    static let rateAdGuardAppUrl = "https://dnsads.vercel.app"
    static let rateAdGuardProAppUrl = "https://dnsads.vercel.app"

    func openAdguardUrl(action: String, from: String, buildVersion: String) {

        let urlString = adguardUrl(action: action, from: from, buildVersion: buildVersion)
        if let url = URL(string: urlString) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
    }

    func adguardUrl(action: String, from: String, buildVersion: String)->String {
        return UIApplication.adguardForwarderUrl
    }

    /// Returns BlockADS portal url
    func adguardUrl(with queryItems: [URLQueryItem]) -> URL? {
        return URL(string: UIApplication.adguardForwarderUrl)
    }

    func openAppStoreToRateApp() {
        if let writeReviewURL = URL(string: Bundle.main.isPro ? UIApplication.rateAdGuardProAppUrl : UIApplication.rateAdGuardAppUrl) {
            UIApplication.shared.open(writeReviewURL, options: [:], completionHandler: nil)
        }
    }
}

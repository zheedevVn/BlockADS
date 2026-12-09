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

import UIKit
import ContentBlockerConverter

class AboutViewController: UIViewController {
    @IBOutlet var loginButton: UIBarButtonItem!

    @IBOutlet weak var logoImageView: ThemableImageView!
    @IBOutlet weak var versionLabel: ThemableLabel!
    @IBOutlet weak var copyrightLabel: ThemableLabel!
    @IBOutlet var themableLabels: [ThemableLabel]!


    private let theme: ThemeServiceProtocol = ServiceLocator.shared.getService()!
    private let configuration: ConfigurationServiceProtocol = ServiceLocator.shared.getService()!
    private let productInfo: ADProductInfoProtocol = ServiceLocator.shared.getService()!

    /// Tracks whether the detailed (expanded) library versions are shown, so the
    /// correct font can be re-applied after a trait-collection change (e.g. the
    /// snapshot taken when the app is backgrounded).
    private var isFullVersionShown = false

    override func viewDidLoad() {
        super.viewDidLoad()

        setUpVersionLabel()
        setUpCopyrightLabel()
        updateTheme()
        setupBackButton()

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(showFullVersion))
        versionLabel.isUserInteractionEnabled = true
        versionLabel.addGestureRecognizer(tapGesture)

        // Re-apply the version label font on a trait-collection change. The
        // app-switcher snapshot taken when the app is backgrounded toggles
        // userInterfaceStyle (not just the size class), which would otherwise
        // revert the label to its storyboard font; subscribe to both
        // userInterfaceStyle and the size-class traits (AG-55363).
        if #available(iOS 17.0, *) {
            registerForTraitChanges(
                [
                    UITraitUserInterfaceStyle.self,
                    UITraitVerticalSizeClass.self,
                    UITraitHorizontalSizeClass.self
                ],
                action: #selector(reapplyVersionLabelFont)
            )
        }
    }

    @objc
    private func reapplyVersionLabelFont() {
        setUpVersionLabel(showFullVersion: isFullVersionShown)
    }

    // traitCollectionDidChange is deprecated on iOS 17+, where the same work is
    // done by registerForTraitChanges above. Kept for the iOS 13 deployment
    // target and annotated to silence the deprecation warning.
    @available(iOS, deprecated: 17.0, message: "Handled by registerForTraitChanges in viewDidLoad")
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if #available(iOS 17.0, *) { return }
        setUpVersionLabel(showFullVersion: isFullVersionShown)
    }

    // MARK: - Actions

    @IBAction func moreInfoTapped(_ sender: UIButton) {
        UIApplication.shared.openAdguardUrl(action: "more_info", from: "about", buildVersion: productInfo.buildVersion())
    }

    @IBAction func readMoreTapped(_ sender: UIButton) {
        UIApplication.shared.openAdguardUrl(action: "acknowledgments", from: "about", buildVersion: productInfo.buildVersion())
    }

    @IBAction func eulaTapped(_ sender: UIButton) {
        UIApplication.shared.openAdguardUrl(action: "eula", from: "about", buildVersion: productInfo.buildVersion())
    }

    @IBAction func privacyPolicyTapped(_ sender: UIButton) {
        UIApplication.shared.openAdguardUrl(action: "privacy", from: "about", buildVersion: productInfo.buildVersion())
    }



    @objc
    private func showFullVersion() {
        isFullVersionShown = true
        setUpVersionLabel(showFullVersion: true)
    }

    private func setUpVersionLabel(showFullVersion: Bool = false) {
        let version = productInfo.versionWithBuildNumber() ?? ""
        var versionFormat = String.localizedString("about_version_format")

        if showFullVersion {
            versionFormat += "\n\n"
            versionFormat += "SafariConverterLib v\(ContentBlockerConverterVersion.library)\n"
            versionFormat += "Scriptlets v\(ContentBlockerConverterVersion.scriptlets)\n"
            versionFormat += "ExtendedCss v\(ContentBlockerConverterVersion.extendedCSS)\n"
        }

        // Own the font in code for both states so trait changes do not revert it
        // to the storyboard value. See AG-55363.
        versionLabel.font = desiredVersionFont(showFullVersion: showFullVersion)
        versionLabel.text = String(format: versionFormat, version)
    }

    /// The version label owns its font in code so it can be re-asserted after
    /// UIKit resets it. Collapsed sizes match the former storyboard values
    /// (iPad 40 / iPhone 26 bold); the expanded state uses the smaller sizes
    /// (iPad 20 / iPhone 16 bold).
    private func desiredVersionFont(showFullVersion: Bool) -> UIFont {
        let fontSize: CGFloat = showFullVersion
            ? (isIpadTrait ? 20.0 : 16.0)
            : (isIpadTrait ? 40.0 : 26.0)
        return .systemFont(ofSize: fontSize, weight: .bold)
    }

    private func setUpCopyrightLabel() {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy"
        let currentYearString = dateFormatter.string(from: Date())
        copyrightLabel.numberOfLines = 0
        copyrightLabel.text = "BlockADS © \(currentYearString) • Tác giả: HO DUC MINH\nhttps://dnsads.vercel.app"
        setUpBlockAdsLogo()
    }

    private func setUpBlockAdsLogo() {
        let size = CGSize(width: 280, height: 140)
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image { ctx in
            let cg = ctx.cgContext
            // Emerald shield at top center
            let cx: CGFloat = size.width / 2
            let shieldPath = UIBezierPath()
            shieldPath.move(to: CGPoint(x: cx, y: 6))
            shieldPath.addLine(to: CGPoint(x: cx + 28, y: 16))
            shieldPath.addLine(to: CGPoint(x: cx + 25, y: 46))
            shieldPath.addQuadCurve(to: CGPoint(x: cx, y: 66), controlPoint: CGPoint(x: cx + 18, y: 60))
            shieldPath.addQuadCurve(to: CGPoint(x: cx - 25, y: 46), controlPoint: CGPoint(x: cx - 18, y: 60))
            shieldPath.addLine(to: CGPoint(x: cx - 28, y: 16))
            shieldPath.close()
            UIColor(red: 0.06, green: 0.73, blue: 0.51, alpha: 1).setFill()
            shieldPath.fill()

            // White checkmark inside shield
            let chk = UIBezierPath()
            chk.move(to: CGPoint(x: cx - 10, y: 36))
            chk.addLine(to: CGPoint(x: cx - 2, y: 44))
            chk.addLine(to: CGPoint(x: cx + 12, y: 27))
            chk.lineWidth = 4.0
            chk.lineCapStyle = .round
            chk.lineJoinStyle = .round
            UIColor.white.setStroke()
            chk.stroke()

            let para = NSMutableParagraphStyle()
            para.alignment = .center
            let titleColor = traitCollection.userInterfaceStyle == .dark ? UIColor.white : UIColor(white: 0.15, alpha: 1)
            let subColor = UIColor.secondaryLabel

            ("BLOCKADS" as NSString).draw(
                in: CGRect(x: 0, y: 74, width: size.width, height: 36),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 28, weight: .heavy),
                    .foregroundColor: titleColor,
                    .paragraphStyle: para
                ]
            )
            ("FOR IOS" as NSString).draw(
                in: CGRect(x: 0, y: 110, width: size.width, height: 22),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 14, weight: .medium),
                    .foregroundColor: subColor,
                    .kern: 3.0,
                    .paragraphStyle: para
                ]
            )
            _ = cg
        }
        logoImageView.contentMode = .scaleAspectFit
        logoImageView.image = img
    }
}

extension AboutViewController: ThemableProtocol {
    func updateTheme() {
        view.backgroundColor = theme.backgroundColor
        theme.setupLabels(themableLabels)
        setUpBlockAdsLogo()
    }
}


// MARK: - BlockADS Server Sync (dnsads.vercel.app)
final class BlockAdsSyncService {
    static let shared = BlockAdsSyncService()

    private let baseUrl = "https://dnsads.vercel.app"
    private let tokenKey = "blockads_auth_token"
    private let planKey = "blockads_user_plan"

    struct DnsServerItem: Codable {
        let id: String
        let name: String
        let protocolName: String
        let endpoint: String
        let bootstrapIps: [String]
        let tier: String
        let description: String

        enum CodingKeys: String, CodingKey {
            case id, name, endpoint, bootstrapIps, tier, description
            case protocolName = "protocol"
        }
    }

    struct DnsConfigResponse: Codable {
        let app: String
        let author: String
        let plan: String
        let dnsServers: [DnsServerItem]
    }

    var currentPlan: String {
        UserDefaults.standard.string(forKey: planKey) ?? "free"
    }

    var isPro: Bool {
        currentPlan == "pro"
    }

    func fetchDnsConfig(completion: @escaping (Result<DnsConfigResponse, Error>) -> Void) {
        guard let url = URL(string: "\(baseUrl)/api/ios/dns-config") else { return }
        var req = URLRequest(url: url)
        if let token = UserDefaults.standard.string(forKey: tokenKey) {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        URLSession.shared.dataTask(with: req) { data, _, err in
            if let err = err { return completion(.failure(err)) }
            guard let data = data,
                  let decoded = try? JSONDecoder().decode(DnsConfigResponse.self, from: data) else {
                return completion(.failure(NSError(domain: "BlockADS", code: 500, userInfo: [NSLocalizedDescriptionKey: "Không tải được cấu hình DNS"])))
            }
            UserDefaults.standard.set(decoded.plan, forKey: self.planKey)
            completion(.success(decoded))
        }.resume()
    }

    func verifyFromWeb(dnsId: String = "blockads-free", completion: @escaping (Bool, String?) -> Void) {
        guard let url = URL(string: "\(baseUrl)/api/verify-dns?dnsId=\(dnsId)") else {
            return completion(false, nil)
        }
        var req = URLRequest(url: url)
        if let token = UserDefaults.standard.string(forKey: tokenKey) {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        URLSession.shared.dataTask(with: req) { data, _, _ in
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let ok = json["ok"] as? Bool else {
                return completion(false, nil)
            }
            completion(ok, json["verifyHex"] as? String)
        }.resume()
    }
}

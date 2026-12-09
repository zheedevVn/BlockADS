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
        presentInfoSheet(
            title: "Thông tin BlockADS",
            body: """
            BlockADS iOS là hệ thống chặn quảng cáo Safari, lọc DNS mã hóa (DoH / DoT / DNSCrypt) và bảo vệ quyền riêng tư toàn hệ thống trên iPhone & iPad.

            • Máy chủ DNS riêng: https://dnsads.vercel.app
            • Hỗ trợ đồng bộ tài khoản Free / Pro & Admin Full Premium.
            • Hỗ trợ tải hồ sơ cấu hình .mobileconfig mã hóa Hex trực tiếp từ cổng web.
            • Tác giả & phát triển: HO DUC MINH.
            """
        )
    }

    @IBAction func readMoreTapped(_ sender: UIButton) {
        presentInfoSheet(
            title: "Hướng dẫn sử dụng BlockADS",
            body: """
            1. Chặn quảng cáo Safari:
               Mở Cài đặt iPhone → Safari → Phần mở rộng → Bật toàn bộ các mục BlockADS.

            2. Chặn quảng cáo toàn hệ thống qua VPN / DNS:
               Bật Bảo vệ DNS trong ứng dụng BlockADS. Hệ thống sẽ tự động đồng bộ máy chủ DNS mã hóa DoH từ https://dnsads.vercel.app theo gói tài khoản của bạn.

            3. Tài khoản Free / Pro & Admin:
               Đăng nhập tài khoản tại mục Bản quyền bằng tài khoản đã đăng ký trên https://dnsads.vercel.app. Tài khoản Admin hoặc gói Pro sẽ tự động mở khoá toàn bộ tính năng Premium.
            """
        )
    }

    @IBAction func eulaTapped(_ sender: UIButton) {
        presentInfoSheet(
            title: "Điều khoản sử dụng BlockADS",
            body: """
            Cập nhật bởi: HO DUC MINH • https://dnsads.vercel.app

            1. Phạm vi sử dụng:
               Ứng dụng BlockADS iOS cung cấp công cụ lọc nội dung Safari và lọc DNS mã hóa nhằm ngăn chặn quảng cáo, trình theo dõi và tên miền độc hại.

            2. Tài khoản & Gói dịch vụ:
               • Gói Free sử dụng máy chủ DoH tiêu chuẩn của BlockADS.
               • Gói Pro mở khóa danh sách DNS VIP tốc độ cao và bộ lọc nâng cao.
               • Việc nâng cấp gói và nạp số dư được thực hiện minh bạch qua https://dnsads.vercel.app.

            3. Quyền sở hữu & Trách nhiệm:
               Mã nguồn giao diện và hệ thống cấu hình BlockADS thuộc quyền quản lý của tác giả HO DUC MINH. Người dùng chịu trách nhiệm sử dụng ứng dụng đúng quy định pháp luật hiện hành.
            """
        )
    }

    @IBAction func privacyPolicyTapped(_ sender: UIButton) {
        presentInfoSheet(
            title: "Chính sách quyền riêng tư",
            body: """
            BlockADS cam kết bảo vệ tối đa quyền riêng tư của người dùng:

            1. Không thu thập lịch sử duyệt web:
               Mọi quy tắc lọc Safari được xử lý trực tiếp trên thiết bị iPhone/iPad của bạn. BlockADS không bán, chia sẻ hoặc theo dõi nội dung trang web bạn truy cập.

            2. Truy vấn DNS mã hóa (DoH / DoT):
               Các truy vấn DNS qua Tunnel được mã hóa khi gửi tới máy chủ https://dnsads.vercel.app để chặn tên miền quảng cáo & mã độc, không lưu trữ dữ liệu nhận dạng cá nhân trái phép.

            3. Thông tin tài khoản:
               Tên đăng nhập và trạng thái gói Free/Pro chỉ dùng để đồng bộ quyền sử dụng giữa ứng dụng và máy chủ https://dnsads.vercel.app.
            """
        )
    }

    private func presentInfoSheet(title: String, body: String) {
        let vc = BlockAdsInfoSheetController(pageTitle: title, bodyText: body, portalUrl: "https://dnsads.vercel.app")
        let nav = UINavigationController(rootViewController: vc)
        present(nav, animated: true)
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

final class BlockAdsInfoSheetController: UIViewController {
    private let pageTitle: String
    private let bodyText: String
    private let portalUrl: String

    init(pageTitle: String, bodyText: String, portalUrl: String) {
        self.pageTitle = pageTitle
        self.bodyText = bodyText
        self.portalUrl = portalUrl
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = pageTitle
        view.backgroundColor = .systemBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Đóng",
            style: .done,
            target: self,
            action: #selector(closeTapped)
        )

        let textView = UITextView()
        textView.translatesAutoresizingMaskIntoConstraints = false
        textView.isEditable = false
        textView.font = .systemFont(ofSize: 16, weight: .regular)
        textView.textColor = .label
        textView.backgroundColor = .clear
        textView.textContainerInset = UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
        textView.text = bodyText

        let openBtn = UIButton(type: .system)
        openBtn.translatesAutoresizingMaskIntoConstraints = false
        openBtn.setTitle("Mở cổng web \(portalUrl)", for: .normal)
        openBtn.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        openBtn.backgroundColor = UIColor(red: 0.06, green: 0.73, blue: 0.51, alpha: 1)
        openBtn.setTitleColor(.white, for: .normal)
        openBtn.layer.cornerRadius = 10
        openBtn.addTarget(self, action: #selector(openPortalTapped), for: .touchUpInside)

        view.addSubview(textView)
        view.addSubview(openBtn)

        NSLayoutConstraint.activate([
            textView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            textView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            textView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            textView.bottomAnchor.constraint(equalTo: openBtn.topAnchor, constant: -12),

            openBtn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            openBtn.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            openBtn.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            openBtn.heightAnchor.constraint(equalToConstant: 48)
        ])
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    @objc private func openPortalTapped() {
        if let url = URL(string: portalUrl) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
    }
}

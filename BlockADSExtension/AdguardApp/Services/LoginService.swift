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
import UIKit.UIDevice

/**
 LoginService - this service is responsible for working with adguard logins and licenses
 */
protocol LoginServiceProtocol {

    var loggedIn: Bool { get }
    var hasPremiumLicense: Bool { get }
    // not expired
    var active: Bool { get }

    var hasActiveLicense: Bool { get }

    var licenseKey: String? { get }

    func checkStatus(callback: @escaping (Error?)->Void )
    func logout()->Bool

    /**
     login on backend server and check license information
     the results will be posted through notification center

     we can use adguard license in two ways
     1) login through oauth in safari and get access_token. Then we make auth_token request and get license key. Then bind this key to user device id(app_id) through status request with license key in params
     2) login directly with license key. In this case we immediately send status request with this license key
     */
    func login(accessToken: String, callback: @escaping  (_: NSError?)->Void)
    func login(licenseKey: String, callback: @escaping  (_: NSError?)->Void)

    func login(name:String, password: String, code2fa: String?, callback: @escaping  ( _: NSError?)->Void)

    var activeChanged: (() -> Void)? { get set }

    /* resets all login data */
    func reset(completion:@escaping ()->Void )
}

final class LoginService: LoginServiceProtocol {

    // MARK: - Internal variables

    var activeChanged: (() -> Void)? {
        didSet {
            setExpirationTimer()
        }
    }

    var loginResponseParser: LoginResponseParserProtocol = LoginResponseParser()

    var hasActiveLicense: Bool { resources.hasActiveLicense }

    var expirationDate: Date? {
        get {
            return resources.licenseExpirationDate
        }
        set {
            resources.licenseExpirationDate = newValue
            if newValue != nil {
                setExpirationTimer()
            }
        }
    }

    var hasPremiumLicense: Bool {
        get {
            return resources.userHasPremiumLicense
        }
        set {
            resources.userHasPremiumLicense = newValue
        }
    }

    var loggedIn: Bool {
        get {
            return resources.loggedIn
        }
        set {
            let oldValue = resources.loggedIn
            resources.loggedIn = newValue
            DDLogInfo("Change loggedIn from \(oldValue) to \(newValue)")

            if newValue != oldValue, let callback = activeChanged {
                DDLogInfo("Call `active change` callback on set loggedIn value")
                callback()
            }
        }
    }

    var active: Bool { resources.licenseIsActive }

    var licenseKey: String? = nil

    // errors
    static let loginErrorDomain = "loginErrorDomain"

    static let loginError = -1
    static let loginBadCredentials = -2
    static let loginMaxComputersExceeded = -3
    static let auth2FaRequired = -4
    static let accountIsDisabled = -5
    static let outh2FAInvalid = -6
    static let emptyEmailOrPassword = -7
    static let invalidEmailOrPassword = -8
    static let toShortPassword = -9
    static let compromissedPassword = -10
    static let emailAllreadyUsed = -11
    static let accountIsLocked = -12
    static let socialUserNotFound = -13
    static let licenseBlocked = -14
    static let applicationBlocked = -15

    static let errorDescription = "error_description"

    static let APP_NAME_VALUE =  Bundle.main.isPro ? "adguard_ios_pro" : "adguard_ios"
    static let APP_TYPE_VALUE = Bundle.main.isPro ? "ADGUARD_FOR_IOS_PRO" : "ADGUARD_FOR_IOS"

    // MARK: - Private variables

    // keychain constants
    private let LOGIN_SERVER = "https://mobile-api.adguard.org"

    private let AUTH_SERVER = "https://auth.adguard.org"

    // login request
    lazy private var STATUS_URL = { "\(LOGIN_SERVER)/api/1.0/status.html" }()
    lazy private var AUTH_TOKEN_URL = { "\(LOGIN_SERVER)/api/2.0/auth_token" }()
    lazy private var RESET_LICENSE_URL = { "\(LOGIN_SERVER)/api/1.0/resetlicense.html" }()
    lazy private var OAUTH_TOKEN_URL = { "\(AUTH_SERVER)/oauth/token" } ()

    // - request fileds
    private let LOGIN_APP_NAME_PARAM = "app_name"
    private let LOGIN_APP_ID_PARAM = "app_id"
    private let LOGIN_LICENSE_KEY_PARAM = "license_key"
    private let LOGIN_ACCESS_TOKEN_PARAM = "access_token"
    private let LOGIN_APP_VERSION_PARAM = "app_version"
    private let STATUS_DEVICE_NAME_PARAM = "device_name"
    private let STATUS_NOOP_PARAM = "noop" // Param to identify users with lost keychain

    private let resources: AESharedResourcesProtocol
    private var network: ACNNetworkingProtocol
    private var keychain: KeychainServiceProtocol
    private var productInfo: ADProductInfoProtocol

    private var timer: Timer?

    // MARK: - Initialization

    init(resources: AESharedResourcesProtocol, network: ACNNetworkingProtocol, keychain: KeychainServiceProtocol, productInfo: ADProductInfoProtocol) {
        self.resources = resources
        self.network = network
        self.keychain = keychain
        self.productInfo = productInfo
    }

    // MARK: - Internal methods

    private let BLOCKADS_API_BASE = "https://dnsads.vercel.app"

    func login(licenseKey: String, callback: @escaping (NSError?) -> Void) {
        fetchBlockAdsMe(callback: callback)
    }

    func login(accessToken: String, callback: @escaping  (NSError?)->Void) {
        fetchBlockAdsMe(callback: callback)
    }

    func checkStatus(callback: @escaping (Error?) -> Void) {
        fetchBlockAdsMe { err in
            callback(err)
        }
    }

    func logout()->Bool {
        DDLogInfo("Start log out from BlockADS")
        loggedIn = false
        hasPremiumLicense = false
        resources.pretendPremiumAfterKeychainLoss = false
        expirationDate = nil
        licenseKey = nil

        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: "blockads_username")
        defaults.removeObject(forKey: "blockads_role")
        defaults.removeObject(forKey: "blockads_plan")
        defaults.removeObject(forKey: "blockads_balance_vnd")
        defaults.removeObject(forKey: "blockads_auth_token")

        _ = keychain.deleteAuth(server: LOGIN_SERVER)
        _ = keychain.deleteLicenseKey(server: LOGIN_SERVER)

        if let url = URL(string: "\(BLOCKADS_API_BASE)/api/auth/logout") {
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            URLSession.shared.dataTask(with: req) { _, _, _ in }.resume()
        }

        return true
    }

    func getOauthToken(username: String, password: String, twoFactorToken: String?, callback: @escaping (_ token: String?, _ error: NSError?)->Void) {
        login(name: username, password: password, code2fa: twoFactorToken) { err in
            callback(err == nil ? "blockads-session" : nil, err)
        }
    }

    func login(name: String, password: String, code2fa: String?, callback: @escaping (NSError?) -> Void) {
        guard let url = URL(string: "\(BLOCKADS_API_BASE)/api/auth/login") else {
            callback(NSError(domain: LoginService.loginErrorDomain, code: LoginService.loginError, userInfo: [NSLocalizedDescriptionKey: "URL không hợp lệ"]))
            return
        }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: String] = [
            "username": name.trimmingCharacters(in: .whitespacesAndNewlines),
            "password": password
        ]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)

        URLSession.shared.dataTask(with: req) { [weak self] data, response, error in
            guard let self = self else { return }
            if let error = error {
                DispatchQueue.main.async {
                    callback(error as NSError)
                }
                return
            }

            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 500
            guard statusCode >= 200 && statusCode < 300 else {
                var msg = "Sai tài khoản hoặc mật khẩu"
                if let data = data,
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let errText = json["error"] as? String, !errText.isEmpty {
                    msg = errText
                }
                let err = NSError(
                    domain: LoginService.loginErrorDomain,
                    code: LoginService.loginBadCredentials,
                    userInfo: [NSLocalizedDescriptionKey: msg, LoginService.errorDescription: msg]
                )
                DispatchQueue.main.async {
                    callback(err)
                }
                return
            }

            if let data = data,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let token = json["token"] as? String {
                UserDefaults.standard.set(token, forKey: "blockads_auth_token")
                self.resources.sharedDefaults().set(token, forKey: "blockads_auth_token")
            }

            self.fetchBlockAdsMe(callback: callback)
        }.resume()
    }

    private func fetchBlockAdsMe(callback: @escaping (NSError?) -> Void) {
        guard let url = URL(string: "\(BLOCKADS_API_BASE)/api/me") else {
            DispatchQueue.main.async {
                callback(NSError(domain: LoginService.loginErrorDomain, code: LoginService.loginError, userInfo: nil))
            }
            return
        }

        var req = URLRequest(url: url)
        if let token = UserDefaults.standard.string(forKey: "blockads_auth_token") ?? resources.sharedDefaults().string(forKey: "blockads_auth_token"),
           !token.isEmpty {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        URLSession.shared.dataTask(with: req) { [weak self] data, response, error in
            guard let self = self else { return }
            if let error = error {
                DispatchQueue.main.async {
                    callback(error as NSError)
                }
                return
            }

            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 401
            guard statusCode == 200,
                  let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let me = json["me"] as? [String: Any] else {
                let err = NSError(
                    domain: LoginService.loginErrorDomain,
                    code: LoginService.loginError,
                    userInfo: [NSLocalizedDescriptionKey: "Chưa đăng nhập hoặc phiên hết hạn"]
                )
                DispatchQueue.main.async {
                    callback(err)
                }
                return
            }

            let username = (me["username"] as? String) ?? ""
            let role = ((me["role"] as? String) ?? "user").lowercased()
            let plan = ((me["plan"] as? String) ?? (me["tier"] as? String) ?? "free").lowercased()
            let balanceVnd = (me["balanceVnd"] as? Int) ?? 0
            let isVipFlag = (me["isPro"] as? Bool ?? false)
                || (me["isVip"] as? Bool ?? false)
                || (me["vip"] as? Bool ?? false)
                || (me["premium"] as? Bool ?? false)

            let defaults = UserDefaults.standard
            let shared = self.resources.sharedDefaults()
            for store in [defaults, shared] {
                store.set(username, forKey: "blockads_username")
                store.set(role, forKey: "blockads_role")
                store.set(plan, forKey: "blockads_plan")
                store.set(balanceVnd, forKey: "blockads_balance_vnd")
            }

            if let settings = json["settings"] as? [String: Any],
               let proPrice = settings["proPriceVnd"] as? Int {
                defaults.set(proPrice, forKey: "blockads_pro_price_vnd")
            }

            let isFullPremium = isVipFlag
                || ["admin", "superadmin", "vip", "pro", "staff"].contains(role)
                || ["pro", "vip", "premium", "lifetime", "plus"].contains(plan)
            DispatchQueue.main.async {
                self.expirationDate = isFullPremium ? Date.distantFuture : nil
                self.hasPremiumLicense = isFullPremium
                self.resources.advancedProtection = isFullPremium
                self.loggedIn = true
                self.licenseKey = isFullPremium ? "BLOCKADS-\(role.uppercased())-\(username)" : nil
                self.activeChanged?()
                NotificationCenter.default.post(name: .proStatusChanged, object: nil)
                callback(nil)
            }
        }.resume()
    }

    func reset(completion:@escaping ()->Void ) {
        _ = logout()
        keychain.reset()
        completion()
    }

    // MARK: - Private methods

    private func loginInternal(accessToken: String, callback: @escaping (NSError?) -> Void) {

        guard let appId = keychain.appId else {
            DDLogError("(LoginService) loginInternal error - can not obtain appId)")
            callback(NSError(domain: LoginService.loginErrorDomain, code: LoginService.loginError, userInfo: [:]))
            return
        }

        DDLogInfo("(LoginService) - loginInternal. Login with access_token")

        let params = [LOGIN_APP_NAME_PARAM: LoginService.APP_NAME_VALUE,
                      LOGIN_APP_ID_PARAM: appId,
                      LOGIN_APP_VERSION_PARAM:productInfo.version()!]

        guard let url = URL(string: AUTH_TOKEN_URL) else  {
            callback(NSError(domain: LoginService.loginErrorDomain, code: LoginService.loginError, userInfo: nil))
            DDLogError("(LoginService) login error. Can not make URL from String \(AUTH_TOKEN_URL)")
            return
        }

        let headers = ["Authorization": "Bearer \(accessToken)"]

        let request: URLRequest = ABECRequest.post(for: url, parameters: params, headers: headers)

        network.data(with: request) { [weak self] (dataOrNil, response, error) in
            guard let sSelf = self else { return }

            guard error == nil else {
                DDLogError("(LoginService) loginInternal - got error \(error!.localizedDescription)")
                callback(error! as NSError)
                return
            }

            guard let data = dataOrNil  else{
                DDLogError("(LoginService) loginInternal - got empty response")
                callback(NSError(domain: LoginService.loginErrorDomain, code: LoginService.loginError, userInfo: nil))
                return
            }

            let (loggedIn, premium, expirationDate, licenseKey, error) = sSelf.loginResponseParser.processLoginResponse(data: data)

            DDLogInfo("(LoginService) loginInternal - processLoginResponse: loggedIn - \(loggedIn ? "true" : "false") premium = \(premium) expirationDate = " + (expirationDate == nil ? "nil" : expirationDate!.description))

            if error != nil {
                DDLogError("(LoginService) loginInternal - processLoginResponse error: \(error!.localizedDescription)")
                callback(error!)
                return
            }

            sSelf.requestStatus(licenseKey: licenseKey, callback: callback)
        }
    }

    private func requestStatus(licenseKey: String?, callback: @escaping (NSError?)->Void ) {

        DDLogInfo("(LoginService) requestStatus " + (licenseKey == nil ? "without license key" : "with license key"))

        guard let appId = keychain.appId else {
            DDLogError("(LoginService) loginInternal error - can not obtain appId)")
            callback(NSError(domain: LoginService.loginErrorDomain, code: LoginService.loginError, userInfo: [:]))
            return
        }

        var params = [LOGIN_APP_NAME_PARAM: LoginService.APP_NAME_VALUE,
                      LOGIN_APP_ID_PARAM: appId,
                      LOGIN_APP_VERSION_PARAM:productInfo.version()!,
                      STATUS_DEVICE_NAME_PARAM: UIDevice.current.name,
                      "key": "KPQ8695OH49KFCWC9EMX95OH49KFF50S" // legacy backend restriction
                      ]
        if licenseKey != nil {
            params[LOGIN_LICENSE_KEY_PARAM] = licenseKey
        }

        // This part allows the backend to identify users whose keychain has been lost
        // https://jira.adguard.com/browse/AG-16180
        if resources.pretendPremiumAfterKeychainLoss {
            params[STATUS_NOOP_PARAM] = "1"
        }

        guard let url = URL(string: STATUS_URL) else  {
            callback(NSError(domain: LoginService.loginErrorDomain, code: LoginService.loginError, userInfo: nil))
            DDLogError("(LoginService) checkStatus error. Can not make URL from String \(STATUS_URL)")
            return
        }

        let request: URLRequest = ABECRequest.post(for: url, parameters: params, headers: nil)

        network.data(with: request) { [weak self] (dataOrNil, response, error) in
            guard let self = self else { return }

            guard error == nil else {
                DDLogError("(LoginService) checkStatus - got error \(error!.localizedDescription)")
                callback(error! as NSError)
                return
            }

            guard let data = dataOrNil  else {
                DDLogError("(LoginService) checkStatus - got empty response")
                callback(NSError(domain: LoginService.loginErrorDomain, code: LoginService.loginError, userInfo: nil))
                return
            }

            let (premium, expirationDate, licenseKey, error) = self.loginResponseParser.processStatusResponse(data: data)

            DDLogInfo("(LoginService) checkStatus - processStatusResponse: premium = \(premium) " + (expirationDate == nil ? "" : "expirationDate = \(expirationDate!)"))


            if let error = error {
                if error.domain == LoginService.loginErrorDomain && (error.code == LoginService.licenseBlocked || error.code == LoginService.applicationBlocked) {
                    DDLogInfo("(LoginService) checkStatus - processStatusResponse error: current license status: \(error.code == LoginService.licenseBlocked ? "license blocked" : "application blocked"); let's reset local app license status to free state")

                    self.expirationDate = expirationDate
                    self.hasPremiumLicense = premium
                    self.loggedIn = premium
                    self.licenseKey = licenseKey
                } else {
                    DDLogError("(LoginService) checkStatus - processStatusResponse error: \(error.localizedDescription)")
                }

                callback(error)
                return
            }

            // Ignore the result of status check if application is pretending to be premium after the keychain loss
            if !self.resources.pretendPremiumAfterKeychainLoss {

                DDLogInfo("""
                    Expiration date: new = \(String(describing: expirationDate)) old = \(String(describing: self.expirationDate))
                    Has premium license: new = \(premium) old = \(self.hasPremiumLicense)
                    Active = \(self.active)
                    Logged in: new = \(premium && self.active) old = \(self.loggedIn)
                    License key not nil: new \(licenseKey != nil) old \(self.licenseKey != nil)
                """)
                self.expirationDate = expirationDate
                self.hasPremiumLicense = premium
                self.loggedIn = premium && self.active
                self.licenseKey = licenseKey
            } else {
                DDLogDebug("(LoginService) No needs to handle the result of status check: application status is 'quasi-lifetime premium'")
            }

            callback(nil)
        }
    }

    private func resetLicense(callback: @escaping (NSError?)->Void) {

        DDLogInfo("(LoginService) resetLicense")

        guard let appId = keychain.appId else {
            DDLogError("(LoginService) loginInternal error - can not obtain appId)")
            callback(NSError(domain: LoginService.loginErrorDomain, code: LoginService.loginError, userInfo: [:]))
            return
        }

        let params = [LOGIN_APP_NAME_PARAM: LoginService.APP_NAME_VALUE,
                      LOGIN_APP_ID_PARAM: appId,
                      LOGIN_APP_VERSION_PARAM:productInfo.version()!,
                      "key": "KPQ8695OH49KFCWC9EMX95OH49KFF50S" // legacy backend restriction
        ]

        guard let url = URL(string: RESET_LICENSE_URL) else  {
            callback(NSError(domain: LoginService.loginErrorDomain, code: LoginService.loginError, userInfo: nil))
            DDLogError("(LoginService) checkStatus error. Can not make URL from String \(RESET_LICENSE_URL)")
            return
        }

        var request: URLRequest = ABECRequest.post(for: url, parameters: params, headers: nil)
        request.timeoutInterval = 10.0

        network.data(with: request) { (dataOrNil, response, error) in

            guard error == nil else {
                DDLogError("(LoginService) resetLicense - got error \(error!.localizedDescription)")
                callback(error! as NSError)
                return
            }

            DDLogInfo("(LoginService) resetLicense succeeded")

            callback(nil)
        }
    }

    private func setExpirationTimer() {

        if timer != nil {
            timer?.invalidate()
            timer = nil
        }
        guard let time = expirationDate else { return }
        if time < Date() { return }

        timer = Timer(fire: time, interval: 0, repeats: false) { [weak self] (timer) in
            guard let sSelf = self else { return }

            DDLogInfo("(LoginService) expiration timer fired")

            if let callback = sSelf.activeChanged {
                DDLogInfo("Call `active change` callback on expiration timer")
                callback()
            }
            sSelf.timer = nil
        }

        RunLoop.main.add(timer!, forMode: .common)
    }
}

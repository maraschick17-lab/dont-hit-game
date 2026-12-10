import Foundation

// Pure decision logic; no network or SDK access. The server marker is public,
// not a credential. A missing, redirected, stale/error, or malformed response
// never authorizes an ad. The checked-in project gate is off; the generated
// distribution project may enable capability, never runtime authorization.
enum ProductionAdPolicy {
    static let bundleID = "com.maraschick.rushtoorbit"
    static let storeID: UInt64 = 6839836090
    static let applicationID = "ca-app-pub-8693607094016406~7461302905"
    static let productionUnit = "ca-app-pub-8693607094016406/1602792363"
    static let productionCrashUnit = "ca-app-pub-8693607094016406/4684879568"
    static let activationURL = URL(string: "https://dont-hit-game.onrender.com/ad-activation.txt")!
    static func permitsBuild(enabled: Bool, physicalRelease: Bool, application: String?, unit: String?, crashUnit: String?) -> Bool {
        enabled && physicalRelease && application == applicationID && unit == productionUnit && crashUnit == productionCrashUnit
    }
    static func permitsRegularCrash(actions: Int, secondsSinceFullScreen: TimeInterval) -> Bool {
        actions >= 2 && secondsSinceFullScreen >= 60
    }
    static func permitsIdentity(verified: Bool, production: Bool, bundle: String?, appID: UInt64?) -> Bool {
        verified && production && bundle == bundleID && appID == storeID
    }
    static func permitsMarker(status: Int, exactURL: Bool, data: Data) -> Bool {
        status == 200 && exactURL && data == Data("rush-to-orbit-ads-v1:enabled\n".utf8)
    }
}

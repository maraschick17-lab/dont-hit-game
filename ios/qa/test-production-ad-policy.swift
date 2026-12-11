import Foundation

@main
struct GateTests {
    static func main() {
        let p = ProductionAdPolicy.self
        for enabled in [false, true] {
            for physical in [false, true] {
                precondition(p.permitsBuild(enabled: enabled, physicalRelease: physical,
                    application: p.applicationID, unit: p.productionUnit, crashUnit: p.productionCrashUnit) == (enabled && physical))
            }
        }
        precondition(!p.permitsBuild(enabled: true, physicalRelease: true, application: "demo", unit: p.productionUnit, crashUnit: p.productionCrashUnit))
        precondition(!p.permitsBuild(enabled: true, physicalRelease: true, application: p.applicationID, unit: "demo", crashUnit: p.productionCrashUnit))
        precondition(!p.permitsBuild(enabled: true, physicalRelease: true, application: p.applicationID, unit: p.productionUnit, crashUnit: "demo"))
        precondition(!p.permitsBuild(enabled: true, physicalRelease: true, application: p.applicationID, unit: p.productionCrashUnit, crashUnit: p.productionUnit))
        for actions in 0...3 { for seconds in [0.0, 59.9, 60.0, 61.0] { precondition(p.permitsRegularCrash(actions: actions, secondsSinceFullScreen: seconds) == (actions >= 2 && seconds >= 60)) } }
        for verified in [false, true] {
            for production in [false, true] {
                precondition(p.permitsIdentity(verified: verified, production: production, bundle: p.bundleID, appID: p.storeID) == (verified && production))
            }
        }
        precondition(!p.permitsIdentity(verified: true, production: true, bundle: "other", appID: p.storeID))
        precondition(!p.permitsIdentity(verified: true, production: true, bundle: p.bundleID, appID: nil))
        precondition(!p.permitsIdentity(verified: true, production: true, bundle: p.bundleID, appID: 1))
        let enabled = Data("rush-to-orbit-ads-v1:enabled\n".utf8)
        precondition(p.permitsMarker(status: 200, exactURL: true, data: enabled))
        for status in [0, 301, 403, 404, 500, 503] {
            precondition(!p.permitsMarker(status: status, exactURL: true, data: enabled))
        }
        precondition(!p.permitsMarker(status: 200, exactURL: false, data: enabled))
        for marker in ["", "rush-to-orbit-ads-v1:disabled\n", "rush-to-orbit-ads-v1:enabled", "<html>enabled</html>"] {
            precondition(!p.permitsMarker(status: 200, exactURL: true, data: Data(marker.utf8)))
        }
        print("Production ad policy: fail-closed build, signed environment identity and exact HTTPS marker decision matrix passed; no SDK requests")
    }
}

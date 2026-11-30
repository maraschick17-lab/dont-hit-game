#!/usr/bin/env python3
"""Choose a real scheme-eligible simulator, never a generic destination."""
import json
import re
import subprocess
import sys
import time

PROJECT = "ios/RushToOrbit.xcodeproj"
SCHEME = "RushToOrbit"
UUID = r"[0-9A-Fa-f]{8}(?:-[0-9A-Fa-f]{4}){3}-[0-9A-Fa-f]{12}"


def run(*args, timeout=120, allow_failure=False):
    result = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                            text=True, timeout=timeout)
    if result.stderr:
        print(result.stderr, file=sys.stderr, end="")
    if result.returncode and not allow_failure:
        raise RuntimeError(f"{args[0]} {args[1:]} exited {result.returncode}: {result.stdout}")
    return result.stdout


def simctl_json(*args):
    return json.loads(run("xcrun", "simctl", "list", *args, "-j"))


def eligible_ids(output):
    # Ignore the generic placeholder, other platforms and ineligible destinations.
    available = output.split("Ineligible destinations", 1)[0]
    ids = set()
    for line in available.splitlines():
        if re.search(r"platform:\s*iOS Simulator\s*,", line):
            match = re.search(r"\bid:\s*(" + UUID + r")\b", line)
            if match:
                ids.add(match.group(1).upper())
    return ids


def destinations():
    output = run("xcodebuild", "-project", PROJECT, "-scheme", SCHEME,
                 "-configuration", "Debug", "-sdk", "iphonesimulator",
                 "CODE_SIGNING_ALLOWED=NO", "-showdestinations", timeout=180)
    print(output, file=sys.stderr)
    return eligible_ids(output)


def version(value):
    return tuple(int(x) for x in value.split("."))


def boot(udid):
    run("xcrun", "simctl", "boot", udid, allow_failure=True)
    run("xcrun", "simctl", "bootstatus", udid, "-b", timeout=180)
    # A successful boot is necessary but not sufficient; Xcode must see it.
    for attempt in range(2):
        if udid.upper() in destinations():
            return True
        if attempt == 0:
            time.sleep(5)
    return False


def select(name):
    print(run("xcodebuild", "-version"), file=sys.stderr)
    sdk = run("xcrun", "--sdk", "iphonesimulator", "--show-sdk-version").strip()
    runtimes = simctl_json("runtimes")["runtimes"]
    ios = {r["identifier"]: r for r in runtimes
           if r.get("isAvailable") and ".iOS-" in r["identifier"]
           and version(r["version"])[0] >= 26}
    print("Available iOS runtimes:", [(k, v["version"]) for k, v in ios.items()],
          "simulator SDK:", sdk, file=sys.stderr)
    devices = simctl_json("devices", "available")["devices"]
    candidates = [(key, d) for key, values in devices.items() if key in ios
                  for d in values if d.get("isAvailable") and d["name"] == name]
    print("Matching devices:", [(key, d["udid"], d["state"]) for key, d in candidates],
          file=sys.stderr)
    # Prefer the SDK-matched runtime, then newest eligible runtime.
    candidates.sort(key=lambda p: (version(ios[p[0]]["version"]) == version(sdk),
                                    version(ios[p[0]]["version"])), reverse=True)
    visible = destinations()
    for key, d in candidates:
        if d["udid"].upper() in visible and boot(d["udid"]):
            return d["udid"]
    # Some hosted images have stale registered device UUIDs. Try the best
    # existing device once, then create a fresh device on the installed SDK
    # runtime. Never choose an unverified UUID or silently skip XCTest.
    if candidates and candidates[0][1]["udid"].upper() not in visible:
        if boot(candidates[0][1]["udid"]):
            return candidates[0][1]["udid"]
    compatible = [r for r in ios.values() if version(r["version"]) == version(sdk)]
    if not compatible:
        raise RuntimeError(f"No available iOS runtime matching simulator SDK {sdk}")
    device_types = simctl_json("devicetypes")["devicetypes"]
    device_type = next((d["identifier"] for d in device_types if d["name"] == name), None)
    if not device_type:
        raise RuntimeError(f"Missing requested simulator device type {name}")
    fresh = run("xcrun", "simctl", "create", "RTO CI " + name,
                device_type, compatible[0]["identifier"]).strip()
    if not re.fullmatch(UUID, fresh):
        raise RuntimeError("simctl did not return a device UUID")
    print("Created fresh SDK-matched simulator:", fresh, file=sys.stderr)
    if boot(fresh):
        return fresh
    raise RuntimeError("No scheme-eligible simulator after fresh creation; inspect destination diagnostics")


if __name__ == "__main__":
    if sys.argv[1:] == ["--self-test"]:
        real = "A6574FEC-AE06-46C2-92CC-F2BBAB2A5601"
        rejected = "07AB3AAD-1CD3-49D8-8BE8-6A00DAE0F963"
        sample = (f"Available destinations:\n{{ platform:iOS Simulator, id:{real}, name:iPhone 17 Pro }}\n"
                  "{ platform:iOS Simulator, id:dvtdevice-placeholder, name:Any iOS Simulator Device }\n"
                  f"Ineligible destinations:\n{{ platform:iOS Simulator, id:{rejected} }}\n")
        assert eligible_ids(sample) == {real}
        assert not eligible_ids("Available destinations:\n{ platform:iOS Simulator, id:placeholder }")
        print("Destination parser self-test passed")
    elif len(sys.argv) == 2:
        print(select(sys.argv[1]))
    else:
        raise SystemExit("Usage: select-simulator.py 'iPhone 17 Pro' or --self-test")

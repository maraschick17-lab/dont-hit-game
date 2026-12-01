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
    command = ("xcrun", "simctl", "list", *args, "-j")
    try:
        return json.loads(run(*command, timeout=120))
    except subprocess.TimeoutExpired as exc:
        if args != ("runtimes",):
            raise
        # A new hosted VM can still be mounting/inspecting its installed
        # runtimes when the first read-only inventory call expires. Allow one
        # bounded follow-up while the service finishes; do not restart it,
        # install runtimes, accept a partial list, or retry application tests.
        print(f"Simulator inventory {args} timed out at {exc.timeout}s; "
              "one read-only initialization follow-up (180s maximum)", file=sys.stderr)
        for stream in (exc.stdout, exc.stderr):
            if stream:
                if isinstance(stream, bytes):
                    stream = stream.decode(errors="replace")
                print(stream[-2000:], file=sys.stderr)
        try:
            return json.loads(run(*command, timeout=180))
        except subprocess.TimeoutExpired as followup:
            for stream in (followup.stdout, followup.stderr):
                if stream:
                    if isinstance(stream, bytes):
                        stream = stream.decode(errors="replace")
                    print(stream[-2000:], file=sys.stderr)
            raise RuntimeError(f"Simulator inventory {args} unavailable before XCTest "
                               "after two bounded reads") from followup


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
    try:
        # Boot may report an already-booted device; bootstatus is authoritative.
        run("xcrun", "simctl", "boot", udid, allow_failure=True)
        # Intel cold boots were still migrating data at the old 180-second
        # cutoff. Let one matching runtime finish rather than churn runtimes.
        run("xcrun", "simctl", "bootstatus", udid, "-b", timeout=360)
        # A successful boot is necessary but not sufficient; Xcode must see it.
        for attempt in range(2):
            if udid.upper() in destinations():
                return True
            if attempt == 0:
                time.sleep(5)
        print(f"Simulator {udid} booted but is not scheme-eligible", file=sys.stderr)
    except (subprocess.TimeoutExpired, RuntimeError) as exc:
        print(f"Simulator {udid} rejected: {exc}", file=sys.stderr)
        if isinstance(exc, subprocess.TimeoutExpired):
            for stream in (exc.stdout, exc.stderr):
                if stream:
                    if isinstance(stream, bytes):
                        stream = stream.decode(errors="replace")
                    print(stream[-2000:], file=sys.stderr)
    # Do not leave a failed boot consuming resources on the hosted runner.
    # Cleanup is best-effort and cannot prevent the next candidate being tried.
    try:
        run("xcrun", "simctl", "shutdown", udid, timeout=25, allow_failure=True)
    except (subprocess.TimeoutExpired, RuntimeError) as exc:
        print(f"Simulator {udid} cleanup failed: {exc}", file=sys.stderr)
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
    compatible = [r for r in ios.values() if version(r["version"]) == version(sdk)]
    if not compatible:
        raise RuntimeError(f"No available iOS runtime matching simulator SDK {sdk}")
    compatible_ids = {r["identifier"] for r in compatible}
    devices = simctl_json("devices", "available")["devices"]
    candidates = [(key, d) for key, values in devices.items() if key in compatible_ids
                  for d in values if d.get("isAvailable") and d["name"] == name]
    print("Matching devices:", [(key, d["udid"], d["state"]) for key, d in candidates],
          file=sys.stderr)
    visible = destinations()
    candidates.sort(key=lambda p: (p[1]["udid"].upper() in visible,
                                    p[1]["state"] == "Booted"), reverse=True)
    # At most one existing device and one fresh device, on the same SDK
    # runtime. Do not restart migration on every installed older runtime.
    runtime_id = compatible[0]["identifier"]
    if candidates:
        runtime_id, device = candidates[0]
        if boot(device["udid"]):
            return device["udid"]
    device_types = simctl_json("devicetypes")["devicetypes"]
    device_type = next((d["identifier"] for d in device_types if d["name"] == name), None)
    if not device_type:
        raise RuntimeError(f"Missing requested simulator device type {name}")
    fresh = run("xcrun", "simctl", "create", "RTO CI " + name,
                device_type, runtime_id).strip()
    if not re.fullmatch(UUID, fresh):
        raise RuntimeError("simctl did not return a device UUID")
    print("Created fresh SDK-matched simulator:", fresh, file=sys.stderr)
    if boot(fresh):
        return fresh
    raise RuntimeError("No scheme-eligible simulator after fresh creation; inspect destination diagnostics")


def self_test_fallback():
    from contextlib import redirect_stderr
    from io import StringIO
    from unittest.mock import patch

    name = "iPhone 17 Pro"
    sdk_runtime = "com.apple.CoreSimulator.SimRuntime.iOS-26-5"
    older_runtime = "com.apple.CoreSimulator.SimRuntime.iOS-26-4"
    stale = "12FCFD0F-7FCF-463F-A605-132A7E18B5D5"
    older = "A6574FEC-AE06-46C2-92CC-F2BBAB2A5601"
    fresh = "11111111-2222-4333-8444-555555555555"
    attempts, shutdowns, creations = [], [], []
    selected_failure = "timeout"
    runtime_data = {"runtimes": [
        {"identifier": sdk_runtime, "version": "26.5", "isAvailable": True},
        {"identifier": older_runtime, "version": "26.4.1", "isAvailable": True},
    ]}
    device_data = {"devices": {
        older_runtime: [{"name": name, "udid": older, "state": "Shutdown", "isAvailable": True}],
        sdk_runtime: [{"name": name, "udid": stale, "state": "Shutdown", "isAvailable": True}],
    }}
    type_data = {"devicetypes": [{"name": name, "identifier": "mock-device-type"}]}

    def fake_run(*args, **kwargs):
        if args == ("xcodebuild", "-version"):
            return "Xcode 26.6"
        if args == ("xcrun", "--sdk", "iphonesimulator", "--show-sdk-version"):
            return "26.5"
        assert args[:2] == ("xcrun", "simctl"), args
        action = args[2]
        if action == "boot":
            return ""
        if action == "bootstatus":
            assert kwargs["timeout"] == 360
            attempts.append(args[3])
            if args[3] == stale:
                if selected_failure == "timeout":
                    raise subprocess.TimeoutExpired(args, 360, output=b"boot still pending")
                raise RuntimeError("mock bootstatus exited 1")
            assert args[3] == fresh
            return ""
        if action == "shutdown":
            shutdowns.append(args[3])
            if args[3] == stale:
                raise subprocess.TimeoutExpired(args, 25)
            return ""
        if action == "create":
            creations.append(args)
            assert args[-2:] == ("mock-device-type", sdk_runtime)
            return fresh
        raise AssertionError(args)

    def fake_simctl(*args):
        return {("runtimes",): runtime_data, ("devices", "available"): device_data,
                ("devicetypes",): type_data}[args]

    for selected_failure in ("timeout", "nonzero"):
        attempts.clear()
        shutdowns.clear()
        creations.clear()
        with patch.object(sys.modules[__name__], "run", side_effect=fake_run), \
             patch.object(sys.modules[__name__], "simctl_json", side_effect=fake_simctl), \
             patch.object(sys.modules[__name__], "destinations",
                          side_effect=[{stale, older}, {fresh}]), \
             redirect_stderr(StringIO()):
            assert select(name) == fresh
        assert attempts == [stale, fresh], attempts
        assert shutdowns == [stale], shutdowns
        assert len(creations) == 1

    # A booted but no-longer-eligible UUID must never reach XCTest.
    with patch.object(sys.modules[__name__], "run", return_value=""), \
         patch.object(sys.modules[__name__], "destinations", return_value=set()), \
         patch.object(time, "sleep"), redirect_stderr(StringIO()):
        assert boot(fresh) is False
    print("Mocked simulator timeout/nonzero/cleanup/fresh fallback self-test passed")


def self_test_inventory():
    from contextlib import redirect_stderr
    from io import StringIO
    from unittest.mock import patch

    command = ("xcrun", "simctl", "list", "runtimes", "-j")
    timeout = subprocess.TimeoutExpired(command, 120, output=b"initializing inventory")
    with patch.object(sys.modules[__name__], "run", side_effect=[timeout, '{"runtimes":[]}']) as mocked, \
         redirect_stderr(StringIO()) as diagnostics:
        assert simctl_json("runtimes") == {"runtimes": []}
    assert mocked.call_count == 2
    assert [c.kwargs["timeout"] for c in mocked.call_args_list] == [120, 180]
    assert all(c.args == command for c in mocked.call_args_list)
    assert "initializing inventory" in diagnostics.getvalue()
    with patch.object(sys.modules[__name__], "run", side_effect=timeout) as mocked, \
         redirect_stderr(StringIO()):
        try:
            simctl_json("runtimes")
        except RuntimeError as exc:
            assert "before XCTest" in str(exc)
        else:
            raise AssertionError("An unavailable inventory must stop before testing")
    assert mocked.call_count == 2, "No unbounded simulator inventory retries"
    with patch.object(sys.modules[__name__], "run", side_effect=timeout) as mocked:
        try:
            simctl_json("devices", "available")
        except subprocess.TimeoutExpired:
            pass
        else:
            raise AssertionError("Only the initial runtime read gets a follow-up")
    assert mocked.call_count == 1
    print("Mocked cold-inventory timeout/recovery/fail-closed self-test passed")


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
        self_test_inventory()
        self_test_fallback()
    elif len(sys.argv) == 2:
        print(select(sys.argv[1]))
    else:
        raise SystemExit("Usage: select-simulator.py 'iPhone 17 Pro' or --self-test")

"""Creates an iPhone simulator with the newest installed iOS version and prints its ID.

Usage: python3 pick_simulator.py <large|small>
"""

import json
import subprocess
import sys


def simctl(*args):
    result = subprocess.run(["xcrun", "simctl", *args],
                            check=True, capture_output=True, text=True)
    return result.stdout


PREFERRED = {
    "large": ["iPhone 17 Pro", "iPhone 17", "iPhone 16 Pro"],
    "small": ["iPhone SE (3rd generation)", "iPhone 16e", "iPhone 17e"],
}

size = sys.argv[1]
runtimes = [r for r in json.loads(simctl("list", "runtimes", "-j"))["runtimes"]
            if r["isAvailable"] and r["identifier"].startswith(
                "com.apple.CoreSimulator.SimRuntime.iOS-")]
if not runtimes:
    sys.exit("No iOS simulator is installed")

runtime = max(runtimes, key=lambda r: [int(n) for n in r["version"].split(".")])
supported = {d["name"]: d["identifier"] for d in runtime["supportedDeviceTypes"]}

for name in PREFERRED[size]:
    if name in supported:
        print(f"Using {name}, iOS {runtime['version']}", file=sys.stderr)
        print(simctl("create", f"UserDirectory {size}", supported[name],
                     runtime["identifier"]).strip())
        break
else:
    sys.exit(f"No {size} iPhone found. Supported: {sorted(supported)}")

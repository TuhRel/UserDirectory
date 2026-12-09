"""Saves the screenshots from an Xcode test result, using the names set in the tests.

Usage: python3 export_screenshots.py <results.xcresult> <output folder>
"""

import json
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

result_path, output = sys.argv[1], pathlib.Path(sys.argv[2])
output.mkdir(parents=True, exist_ok=True)

with tempfile.TemporaryDirectory() as folder:
    subprocess.run(["xcrun", "xcresulttool", "export", "attachments",
                    "--path", result_path, "--output-path", folder], check=True)
    manifest = json.loads((pathlib.Path(folder) / "manifest.json").read_text())

    saved = 0
    for test in manifest:
        for item in test["attachments"]:
            # Xcode adds extra text after our name, such as "01-home_0_<ID>.png".
            match = re.match(r"(\d\d-[a-z-]+)", item["suggestedHumanReadableName"])
            if match:
                source = pathlib.Path(folder) / item["exportedFileName"]
                shutil.copy(source, output / f"{match.group(1)}{source.suffix}")
                saved += 1

print(f"Saved {saved} screenshots")
if saved == 0:
    sys.exit("No screenshots found")

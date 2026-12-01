"""Measure alternating Living Depth configurations on a booted simulator.

Install the Debug RoomRush build first. Runs use its isolated QA journal.
Usage: python3 Tools/measure_depth.py SIMULATOR_UDID OUTPUT_DIRECTORY
"""
import argparse
import json
from pathlib import Path
import subprocess
import time


BUNDLE = "games.lumenworks.roomrush"


def simctl(*args):
    return subprocess.check_output(["xcrun", "simctl", *args], text=True).strip()


def measure(udid, destination, mode):
    report = Path(simctl("get_app_container", udid, BUNDLE, "data")) / "Documents/FrameSample.json"
    previous = report.stat().st_mtime_ns if report.exists() else None
    simctl("launch", "--terminate-running-process", udid, BUNDLE, "-qa", "-fresh", "-room", "23",
           "-stress-room", "-frame-sample", "-depth-mode", mode)
    deadline = time.monotonic() + 60
    while time.monotonic() < deadline:
        if report.exists() and report.stat().st_mtime_ns != previous:
            data = json.loads(report.read_bytes())
            if not data.get("stressEncounter") or data.get("livingDepthPreference") != mode:
                raise RuntimeError("The installed app produced a report for a different configuration")
            destination.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n")
            print(f"{destination.name}: {data['meanCallbacksPerSecond']:.2f} callbacks/s, "
                  f"p95 update {data['updateWorkMs']['p95']:.3f} ms", flush=True)
            return
        time.sleep(0.5)
    raise TimeoutError("No new frame sample after 60 seconds; check the simulator foreground and Debug build")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("udid")
    parser.add_argument("directory", type=Path)
    args = parser.parse_args()
    args.directory.mkdir(parents=True, exist_ok=True)
    # Reverse the order in the second pair to reduce warm-cache/order bias.
    for index, mode in enumerate(["off", "subtle", "subtle", "off"]):
        measure(args.udid, args.directory / f"stress-{index + 1}-{mode}.json", mode)

"""Capture matching frozen scenes and live timing on an installed Debug simulator build."""
import argparse
import json
from pathlib import Path
import time

from measure_depth import BUNDLE, simctl

SCENES = {"hall": ["-living-castle"], "grove": ["-room", "3"], "boss": ["-room", "6"]}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("udid")
    parser.add_argument("output", type=Path)
    parser.add_argument("edition", choices=["checkpoint", "classic", "ink"])
    parser.add_argument("--display", default="internal")
    parser.add_argument("--scene", choices=SCENES, help="Recapture one scene after a painting or layout correction.")
    parser.add_argument("--timing", action="store_true")
    args = parser.parse_args()
    args.output.mkdir(exist_ok=True, parents=True)
    style = ["-classic-art"] if args.edition == "classic" else []
    report = Path(simctl("get_app_container", args.udid, BUNDLE, "data")) / "Documents/FrameSample.json"

    def measured_scene(scene):
        last = report.stat().st_mtime_ns if report.exists() else None
        simctl("launch", "--terminate-running-process", args.udid, BUNDLE, "-qa", "-fresh",
               "-frame-sample", *style, *scene)
        for _ in range(180):
            if report.exists() and report.stat().st_mtime_ns != last:
                metrics = json.loads(report.read_bytes())
                expected_room = int(scene[scene.index("-room") + 1]) if "-room" in scene else 0
                if metrics["room"] != expected_room:
                    raise RuntimeError(f"Expected room {expected_room}, measured room {metrics['room']}")
                if args.edition != "checkpoint":
                    assert metrics["artStyle"] == ("inkAndCel" if args.edition == "ink" else "classic"), metrics["artStyle"]
                return metrics
            time.sleep(.5)
        raise TimeoutError(f"No new measurement for {scene}")

    for name, scene in SCENES.items():
        if args.scene is not None and args.scene != name:
            continue
        # Wait for a full window of actual stage callbacks after a cold launch.
        measured_scene([*scene, "-depth-still", "-depth-mode", "subtle"])
        simctl("io", args.udid, "screenshot", "--display=" + args.display,
               "--type=jpeg", str(args.output / f"{args.edition}-{name}.jpg"))
    if args.timing:
        for name, scene in [("hall", ["-living-castle"]), ("stress", ["-room", "23", "-stress-room"])]:
            metrics = measured_scene([*scene])
            (args.output / f"{args.edition}-{name}.json").write_text(json.dumps(metrics, indent=2) + "\n")
    simctl("terminate", args.udid, BUNDLE)

if __name__ == "__main__":
    main()

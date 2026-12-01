"""Compare the two renderers on a physical device with an isolated, DEBUG-enabled bundle."""
import argparse
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import time

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("device")
    parser.add_argument("bundle")
    parser.add_argument("directory", type=Path)
    args = parser.parse_args()
    args.directory.mkdir(parents=True, exist_ok=True)
    base = ["xcrun", "devicectl", "device"]
    previous_sample = None
    with TemporaryDirectory() as directory:
        local = Path(directory) / "sample.json"
        for scene, style in [("hall", "classic"), ("hall", "inkAndCel"),
                             ("stress", "inkAndCel"), ("stress", "classic")]:
            flags = ["-living-castle"] if scene == "hall" else ["-room", "23", "-stress-room"]
            if style == "classic":
                flags.append("-classic-art")
            subprocess.run(base + ["process", "launch", "--device", args.device, "--terminate-existing",
                                   args.bundle, "--", "-qa", "-fresh", "-frame-sample", *flags], check=True)
            time.sleep(10)
            deadline = time.monotonic() + 55
            while time.monotonic() < deadline:
                result = subprocess.run(base + ["copy", "from", "--device", args.device, "--timeout", "9",
                    "--domain-type", "appDataContainer", "--domain-identifier", args.bundle,
                    "--source", "Documents/FrameSample.json", "--destination", str(local)], capture_output=True)
                if result.returncode == 0 and local.exists():
                    data = local.read_bytes()
                    m = json.loads(data)
                    if (m.get("artStyle") == style and m.get("room") == (23 if scene == "stress" else 0)
                            and m.get("stressEncounter") == (scene == "stress")
                            and data != previous_sample):
                        (args.directory / f"physical-{scene}-{style}.json").write_bytes(data)
                        print(scene, style, m["meanCallbacksPerSecond"], m["callbackIntervalsMs"], flush=True)
                        previous_sample = data
                        break
                time.sleep(1)
            else:
                raise RuntimeError(f"No fresh {style} sample for {scene}.")

if __name__ == "__main__":
    main()

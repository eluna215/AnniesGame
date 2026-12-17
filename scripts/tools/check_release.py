"""Run local gameplay and font checks with disposable Godot user directories."""

import argparse
import os
from pathlib import Path
import subprocess
import sys
import tempfile


ROOT = Path(__file__).resolve().parents[2]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot", help="Godot console executable")
    args = parser.parse_args()
    subprocess.run([sys.executable, "fonts/subset_emoji.py", "--check"], cwd=ROOT, check=True)
    with tempfile.TemporaryDirectory(prefix="bloomville-check-") as scratch:
        for suite in ("flow", "flow=piano", "flow=saves", "flow=welcome", "flow=features", "flow=outings"):
            work = Path(scratch) / suite.replace("=", "-")
            work.mkdir()
            env = os.environ.copy()
            for key in ("APPDATA", "LOCALAPPDATA", "XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME", "HOME"):
                env[key] = str(work)
            run = subprocess.run(
                [args.godot, "--headless", "--fixed-fps", "60", "--path", str(ROOT),
                 "--quit-after", "25000", "--", f"--{suite}"],
                cwd=ROOT, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                encoding="utf-8", errors="replace", timeout=180,
            )
            markers = ("FLOW FAIL", "SCRIPT ERROR", "ERROR:", "WARNING:")
            lines = run.stdout.splitlines()
            count = sum("FLOW ok" in line for line in lines)
            if (run.returncode or not count or "FLOW DONE" not in run.stdout
                    or any(marker in run.stdout for marker in markers)):
                failures = [line for line in lines if any(marker in line for marker in markers)]
                print(*(failures[:30] or lines[-8:]), sep="\n")
                raise SystemExit(f"{suite} failed or did not finish")
            print(f"{suite} passed {count} checks", flush=True)


if __name__ == "__main__":
    main()

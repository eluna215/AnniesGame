"""Check gameplay, optional loopback profile transfers and a staged browser upgrade."""

import argparse
from contextlib import contextmanager
import hashlib
import os
from pathlib import Path
import socket
import subprocess
import sys
import tempfile
import time


ROOT = Path(__file__).resolve().parents[2]
SUITES = ("flow", "flow=piano", "flow=saves", "flow=welcome", "flow=features", "flow=outings", "motiontest")
MARKERS = ("FLOW FAIL", "SCRIPT ERROR", "ERROR:", "WARNING:")


def isolated_env(work):
    work.mkdir()
    env = os.environ.copy()
    for key in ("APPDATA", "LOCALAPPDATA", "XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME", "HOME"):
        env[key] = str(work)
    return env


def check_game(godot, scratch, suite, port=None):
    work = scratch / suite.replace("=", "-")
    args = [godot, "--headless", "--path", str(ROOT)]
    if port is None:
        args.extend(["--fixed-fps", "60"])
    # The full tour now plays through every pet visit and walks the diner orders.
    frame_limit = 32000 if suite == "flow" else (25000 if port is None else 7200)
    args.extend(["--quit-after", str(frame_limit), "--", "--" + suite])
    if port is not None:
        # Network clients need real time for HTTP and the relay to respond.
        args.append(f"--server=127.0.0.1:{port}")
    run = subprocess.run(
        args, cwd=ROOT, env=isolated_env(work), stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        encoding="utf-8", errors="replace", timeout=240,
    )
    lines = run.stdout.splitlines()
    count = sum("FLOW ok" in line for line in lines)
    failures = [line for line in lines if any(marker in line for marker in MARKERS)]
    if run.returncode or not count or "FLOW DONE" not in run.stdout or failures:
        print(*(failures[:30] or lines[-8:]), sep="\n")
        raise SystemExit(f"{suite} failed or did not finish")
    print(f"{suite} passed {count} checks", flush=True)
    return work


def available_port():
    # The game pairs its HTTP port with a WebSocket listener ten ports higher.
    for _ in range(30):
        with socket.socket() as web, socket.socket() as relay:
            web.bind(("127.0.0.1", 0))
            port = web.getsockname()[1]
            if port > 65525 or port in (24843, 24844, 24853):
                continue
            try:
                relay.bind(("127.0.0.1", port + 10))
            except OSError:
                continue
            return port
    raise SystemExit("No free local port pair for profile checks")


@contextmanager
def profile_server(godot, scratch):
    port = available_port()
    log = scratch / "relay.log"
    args = [godot, "--headless", "--path", str(ROOT), "--", f"--relay={port}", "--isolated-profiles"]
    with log.open("wb") as output, subprocess.Popen(
        args, cwd=ROOT, env=isolated_env(scratch / "relay"), stdout=output, stderr=subprocess.STDOUT,
    ) as server:
        try:
            deadline = time.monotonic() + 45
            while time.monotonic() < deadline and server.poll() is None:
                text = log.read_text(encoding="utf-8", errors="replace")
                if f"running on port {port}." in text:
                    break
                time.sleep(0.2)
            else:
                raise SystemExit("Test relay failed to start\n" + log.read_text(errors="replace")[-1200:])
            yield port
            if server.poll() is not None or any(marker in log.read_text(errors="replace") for marker in MARKERS):
                raise SystemExit("Test relay failed\n" + log.read_text(errors="replace")[-1200:])
        finally:
            if server.poll() is None:
                server.terminate()
                try:
                    server.wait(timeout=10)
                except subprocess.TimeoutExpired:
                    server.kill()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot", help="Godot console executable")
    parser.add_argument("--profiles", action="store_true", help="Also run isolated profile and transfer checks")
    parser.add_argument("--web", type=Path, help="Check a staged web export in desktop WebKit")
    parser.add_argument("--previous", type=Path, help="Test upgrade from this web export to --web with a sample save")
    args = parser.parse_args()
    if args.previous and not args.web:
        parser.error("--previous requires --web")
    git = subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT, capture_output=True, text=True)
    print("Source HEAD", git.stdout.strip() or "unavailable", flush=True)
    if args.web:
        package = args.web / "index.pck"
        print("Staged package SHA-256", hashlib.sha256(package.read_bytes()).hexdigest(), flush=True)
    subprocess.run([sys.executable, "fonts/subset_emoji.py", "--check"], cwd=ROOT, check=True)
    with tempfile.TemporaryDirectory(prefix="bloomville-check-") as scratch_dir:
        scratch = Path(scratch_dir)
        for suite in SUITES:
            check_game(args.godot, scratch, suite)
        if args.profiles or args.previous:
            with profile_server(args.godot, scratch) as port:
                for suite in ("proftest", "saveconflicts", "save-transfer=upload,BLOOMCHECK", "save-transfer=load,BLOOMCHECK"):
                    load_dir = check_game(args.godot, scratch, suite, port)
        if args.web:
            command = ["node", "scripts/tools/check_web.cjs", str(args.web.resolve())]
            if args.previous:
                fixtures = list(load_dir.rglob("BLOOMCHECK-transfer-test.dat"))
                if len(fixtures) != 1:
                    raise SystemExit("No unique transfer save was created in the temporary profile")
                command.extend([str(args.previous.resolve()), str(fixtures[0])])
            subprocess.run(command, cwd=ROOT, check=True, timeout=720)


if __name__ == "__main__":
    main()

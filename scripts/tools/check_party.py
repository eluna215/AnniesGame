"""Run the play-together games with independent clients and an isolated relay."""
import argparse
from contextlib import ExitStack
from pathlib import Path
import subprocess
import tempfile
import time

from check_release import ROOT, MARKERS, profile_server, isolated_env

GAMES = ("grocery", "chef", "farm", "fish", "farm,four", "cake", "fort", "hunt", "visit", "birthday", "ttt", "c4", "rps",
         "hide", "pool", "goal", "hockey", "bowl", "kart", "cake,quit", "fort,four")


def check_round(godot, work, port, game):
    friends = 3 if "four" in game else (2 if game == "hide" else 1)
    with ExitStack() as files:
        clients = []

        def start(flag):
            i = len(clients)
            folder = work / f"player-{i}"
            log = work / f"{i}.log"
            out = files.enter_context(log.open("wb"))
            process = subprocess.Popen(
                [godot, "--headless", "--max-fps", "45", "--path", str(ROOT), "--",
                 f"--server=127.0.0.1:{port}", *flag],
                cwd=ROOT, env=isolated_env(folder), stdout=out, stderr=subprocess.STDOUT)
            clients.append((process, log))

        try:
            start([f"--partyhost={game},net"])
            limit = time.monotonic() + 35
            code = ""
            while time.monotonic() < limit and clients[0][0].poll() is None:
                path = next((work / "player-0").rglob("mp_code.txt"), None)
                if path:
                    code = path.read_text().strip()
                    if code:
                        break
                time.sleep(0.2)
            if not code:
                raise SystemExit("No test room code for " + game)
            for _ in range(friends):
                start(["--partyjoin=net" + (",quit" if "quit" in game else ""), "--code=" + code])
            limit = time.monotonic() + 145
            while any(p.poll() is None for p, _ in clients):
                if time.monotonic() >= limit or any(p.returncode for p, _ in clients):
                    raise SystemExit("Client failed or timed out in " + game)
                time.sleep(0.25)
            checks = 0
            for p, log in clients:
                output = log.read_text(encoding="utf-8", errors="replace")
                if p.returncode or "FLOW DONE" not in output or any(m in output for m in MARKERS):
                    raise SystemExit("Round failed in " + game)
                checks += output.count("FLOW ok")
            print(f"{game} · {len(clients)} players passed {checks} checks", flush=True)
        except BaseException:
            for _, log in clients:
                report = log.read_text(encoding="utf-8", errors="replace")
                print(report[:1000], report[-900:])
            raise
        finally:
            for p, _ in clients:
                if p.poll() is None:
                    p.terminate()
                    p.wait(timeout=10)


if __name__ == "__main__":
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("--godot", default="godot")
    args.add_argument("games", nargs="*", metavar="GAME")
    options = args.parse_args()
    with tempfile.TemporaryDirectory(prefix="bloomville-party-") as tmp, ExitStack() as cleanup:
        root = Path(tmp)
        # The Windows console launcher can exit just before the game closes its log.
        cleanup.callback(time.sleep, 1.0)
        with profile_server(options.godot, root) as relay:
            for game in options.games or GAMES:
                if game not in GAMES:
                    args.error("Unknown game " + game)
                directory = root / game
                directory.mkdir()
                check_round(options.godot, directory, relay, game)

"""Run upstream's prepare.py (all of tdesktop's libraries) inside a time budget.

A GitHub job is killed at 6 hours and the first run needs longer than that.
prepare.py records each finished library, so stopping between two of them loses
nothing: the next job restores the cache and carries on. After --soft minutes no
new library is started; at --hard minutes the one being built is dropped.

Outputs (GITHUB_OUTPUT): done=true when every library is ready, built=<count>.
Exit code: 0 for done or out of time, 1 when a library failed to build.

Usage: python prepare-libs.py <build root holding tdesktop\\> --soft 150 --hard 320
"""
import argparse
import os
import re
import shutil
import subprocess
import sys
import threading
import time

STAGE = re.compile(rb"^\[(\d+)/(\d+)\]\((Libraries|ThirdParty)/([^#)]+)")

parser = argparse.ArgumentParser()
parser.add_argument("root")
parser.add_argument("--soft", type=float, required=True)
parser.add_argument("--hard", type=float, required=True)
args = parser.parse_args()

begin = time.monotonic()
stopped = threading.Event()


def minutes():
    return (time.monotonic() - begin) / 60


def say(text):
    sys.stdout.buffer.write(f"\n=== {minutes():.0f} min: {text}\n".encode())
    sys.stdout.buffer.flush()


prepare = os.path.join(args.root, "tdesktop", "Telegram", "build", "prepare", "prepare.py")
child = subprocess.Popen(
    [sys.executable, "-u", prepare, "silent"],
    stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)


def stop(why):
    say(f"stopping, {why}")
    stopped.set()
    subprocess.run(["taskkill", "/F", "/T", "/PID", str(child.pid)], stdout=subprocess.DEVNULL)


timer = threading.Timer(args.hard * 60, stop, ["out of time in the middle of a library"])
timer.daemon = True
timer.start()

current, started, times = None, 0.0, []


def follow():
    global current, started
    for line in child.stdout:
        sys.stdout.buffer.write(line)
        sys.stdout.buffer.flush()
        found = STAGE.match(line)
        if not found or stopped.is_set():
            continue
        if current:
            times.append((current[1], minutes() - started))
            current = None
        if line.rstrip().endswith(b"BUILDING:"):
            current, started = (found[3].decode(), found[4].decode()), minutes()
            if started >= args.soft:
                stop(f"not starting {current[1]} this late")


# Wait for prepare.py itself, not for the end of its output: daemons the builds
# leave behind (gpg-agent, mspdbsrv) hold the pipe open for hours.
reader = threading.Thread(target=follow, daemon=True)
reader.start()
code = child.wait()
reader.join(timeout=15)
timer.cancel()

if current and not stopped.is_set() and code == 0:
    times.append((current[1], minutes() - started))
if stopped.is_set() and current:
    where = [args.root, current[0]] + (["win64"] if current[0] == "Libraries" else []) + [current[1]]
    shutil.rmtree(os.path.join(*where), ignore_errors=True)

done = code == 0 and not stopped.is_set()
say("all libraries ready" if done else "more to build in the next job" if stopped.is_set() else f"FAILED, exit code {code}")
for name, took in sorted(times, key=lambda item: -item[1]):
    print(f"  {took:6.1f} min  {name}")
if output := os.environ.get("GITHUB_OUTPUT"):
    with open(output, "a") as file:
        file.write(f"done={'true' if done else 'false'}\nbuilt={len(times)}\n")
sys.stdout.flush()
os._exit(0 if done or stopped.is_set() else 1)  # the reader may still be blocked

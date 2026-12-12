#!/usr/bin/env python3
"""Home Assistant answers; the decision model judges each of its MCP tools, and broadcasting on speakers always asks.

Usage: python3 test.py   (reads machine.env and versions.lock)"""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.path.insert(0, os.path.join(ROOT, "tests"))
sys.path.insert(0, os.path.join(ROOT, "modules", "decision"))
from owui import Report, env_file  # noqa: E402
import adapter  # noqa: E402

TOOLS = ("homeassistant__GetLiveContext", "llm__GetDateTime", "todo__get_items", "intent__HassTurnOn",
         "intent__HassTurnOff", "todo__HassListAddItem", "todo__HassListCompleteItem")
PROBE = """
import urllib.error, urllib.request
try:
    urllib.request.urlopen("http://home-assistant:8123/api/", timeout=10)
    print("open")
except urllib.error.HTTPError as e:
    print(e.code)
"""


def main():
    m, lock = env_file("machine.env"), env_file("versions.lock")
    t = Report("modules / home-assistant")
    r = subprocess.run(["docker", "run", "--rm", f"--network={m['ALICE_NET_CORE']}", "--entrypoint", "python3",
                        lock["PYTHON_IMAGE"], "-c", PROBE], capture_output=True, text=True)
    ok = r.stdout.strip() == "401"
    t.check(ok, "Home Assistant answers and asks for a token", "" if ok else (r.stdout + r.stderr)[-200:])
    passed = [n for n in TOOLS if adapter.listed(f"home_{n}") == "pass"]
    t.check(not passed, "no Home Assistant tool runs without the decision model", ", ".join(passed))
    t.check(adapter.listed("home_intent__HassBroadcast") == "ask", "a broadcast on the speakers always asks")
    t.done()


if __name__ == "__main__":
    main()

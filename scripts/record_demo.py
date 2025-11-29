"""Capture live local checks as a short asciicast with pauses for reading."""

import json
import shlex
import subprocess
from pathlib import Path

RESET = "\033[0m"
BLUE = "\033[1;38;2;159;197;244m"
PEACH = "\033[1;38;2;255;178;123m"
GREEN = "\033[1;38;2;130;220;175m"
PAGES = [
    (
        "01   TWO SERVICES  /  ONE API",
        ["curl -fsS localhost:5000/api/time", "curl -fsS localhost:8080/api/time"],
    ),
    (
        "02   PERSISTENT VISITS  /  FLASK",
        [
            "curl -fsS localhost:5000/visits",
            "curl -fsS -o /dev/null localhost:5000/",
            "curl -fsS localhost:5000/visits",
        ],
    ),
    (
        "03   SCRAPES  /  LOG DELIVERY",
        ["python3 scripts/check_observability.py"],
    ),
]


def events():
    yield {"version": 2, "width": 80, "height": 13}
    clock = 0.0
    for heading, commands in PAGES:
        frame = f"\033[?25l\033[2J\033[H\r\n   {PEACH}{heading}{RESET}\r\n\r\n"
        for command in commands:
            output = subprocess.check_output(
                shlex.split(command), text=True, timeout=90
            )
            frame += f"   {GREEN}$ {RESET}{command}\r\n"
            for line in output.strip().splitlines()[-1:]:
                frame += f"   {BLUE}{line}{RESET}\r\n"
            yield [clock, "o", frame + "\r\n"]
            frame = ""
            clock += 1.15
        clock += 2.4


if __name__ == "__main__":
    path = Path("build/demo.cast")
    path.parent.mkdir(exist_ok=True)
    path.write_text("".join(json.dumps(event) + "\n" for event in events()))

#!/usr/bin/env python3
"""Giant digital clock widget for Tash. Uses only the Python standard library."""
import json
from datetime import datetime
from zoneinfo import ZoneInfo

DIGITS = {
    "0": (" █████ ", "██   ██", "██   ██", "██   ██", " █████ "),
    "1": ("   ██  ", " ████  ", "   ██  ", "   ██  ", " ██████"),
    "2": (" █████ ", "██   ██", "    ██ ", "  ██   ", "███████"),
    "3": ("██████ ", "     ██", "  ████ ", "     ██", "██████ "),
    "4": ("██  ██ ", "██  ██ ", "███████", "    ██ ", "    ██ "),
    "5": ("███████", "██     ", "██████ ", "     ██", "██████ "),
    "6": (" █████ ", "██     ", "██████ ", "██   ██", " █████ "),
    "7": ("███████", "    ██ ", "   ██  ", "  ██   ", "  ██   "),
    "8": (" █████ ", "██   ██", " █████ ", "██   ██", " █████ "),
    "9": (" █████ ", "██   ██", " ██████", "     ██", " █████ "),
    ":": ("   ", " ██", "   ", " ██", "   "),
}

def big_time(value):
    rows = [""] * 5
    for char in value:
        glyph = DIGITS[char]
        for i in range(5):
            rows[i] += glyph[i] + " "
    return "\n".join(rows)

now = datetime.now().astimezone()
clock = now.strftime("%H:%M:%S")
date = now.strftime("%A, %d %B %Y")
zone = now.tzname() or "Local time"

print(json.dumps({
    "widgets": [{
        "title": "TASH CLOCK",
        "value": big_time(clock),
        "detail": f"{date}  •  {zone}",
        "status": "ok"
    }]
}, ensure_ascii=False))

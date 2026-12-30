#!/usr/bin/env python3
"""Tash dashboard status widget for the Tash AI CLI."""
import json
import os
import sys

key = os.environ.get("TASH_AI_API_KEY") or os.environ.get("OPENAI_API_KEY")
provider = os.environ.get("TASH_AI_BASE_URL", "https://api.openai.com/v1").rstrip("/")
model = os.environ.get("TASH_AI_MODEL", "gpt-4.1-mini")

if key:
    value = "Configured"
    detail = "API key found in environment. Run chat.py to start a session."
    status = "ok"
else:
    value = "API key missing"
    detail = "Set TASH_AI_API_KEY (or OPENAI_API_KEY) before using Tash AI."
    status = "warn"

print(json.dumps({"widgets": [{
    "title": "Tash AI",
    "value": value,
    "detail": f"{detail} Model: {model}. Endpoint: {provider}",
    "status": status
}]}))

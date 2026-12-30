#!/usr/bin/env python3
"""Small interactive chat CLI for OpenAI-compatible Chat Completions APIs."""
import json
import os
import sys
import urllib.error
import urllib.request

DEFAULT_URL = "https://api.openai.com/v1"
DEFAULT_MODEL = "gpt-4.1-mini"
SYSTEM = "You are Tash AI, a concise and helpful assistant running in a terminal."


def stream_chat(base_url, model, api_key, messages):
    url = base_url.rstrip("/") + "/chat/completions"
    payload = json.dumps({
        "model": model,
        "messages": messages,
        "stream": True,
    }).encode("utf-8")
    request = urllib.request.Request(
        url,
        data=payload,
        headers={
            "Authorization": "Bearer " + api_key,
            "Content-Type": "application/json",
            "Accept": "text/event-stream",
        },
        method="POST",
    )
    parts = []
    with urllib.request.urlopen(request, timeout=120) as response:
        for raw in response:
            line = raw.decode("utf-8", errors="replace").strip()
            if not line or not line.startswith("data:"):
                continue
            data = line[5:].strip()
            if data == "[DONE]":
                break
            try:
                event = json.loads(data)
                choices = event.get("choices") or []
                if not choices:
                    continue
                delta = choices[0].get("delta") or {}
                chunk = delta.get("content")
                if isinstance(chunk, str) and chunk:
                    print(chunk, end="", flush=True)
                    parts.append(chunk)
            except json.JSONDecodeError:
                continue
    print()
    return "".join(parts)


def main():
    api_key = os.environ.get("TASH_AI_API_KEY") or os.environ.get("OPENAI_API_KEY")
    if not api_key:
        print("Tash AI: API key not found.", file=sys.stderr)
        print("Set TASH_AI_API_KEY (recommended) or OPENAI_API_KEY.", file=sys.stderr)
        return 2

    base_url = os.environ.get("TASH_AI_BASE_URL", DEFAULT_URL)
    model = os.environ.get("TASH_AI_MODEL", DEFAULT_MODEL)
    messages = [{"role": "system", "content": SYSTEM}]

    print("Tash AI | interactive terminal chat")
    print("Provider endpoint:", base_url)
    print("Model:", model)
    print("Commands: /clear clears history, /exit quits. Ctrl+C also quits.")
    print("Your API key is read from the environment and is never written to disk.\n")

    while True:
        try:
            prompt = input("you> ").strip()
        except (EOFError, KeyboardInterrupt):
            print("\nTash AI closed.")
            return 0
        if not prompt:
            continue
        if prompt.lower() in ("/exit", "/quit"):
            print("Tash AI closed.")
            return 0
        if prompt.lower() == "/clear":
            messages = [{"role": "system", "content": SYSTEM}]
            print("Conversation history cleared.")
            continue

        messages.append({"role": "user", "content": prompt})
        print("ai> ", end="", flush=True)
        try:
            answer = stream_chat(base_url, model, api_key, messages)
            messages.append({"role": "assistant", "content": answer})
        except urllib.error.HTTPError as exc:
            body = exc.read().decode("utf-8", errors="replace")
            print("\nAPI error (HTTP " + str(exc.code) + "): " + body[:1200], file=sys.stderr)
            messages.pop()
        except urllib.error.URLError as exc:
            print("\nNetwork error: " + str(exc.reason), file=sys.stderr)
            messages.pop()
        except Exception as exc:
            print("\nRequest failed: " + str(exc), file=sys.stderr)
            messages.pop()


if __name__ == "__main__":
    raise SystemExit(main())

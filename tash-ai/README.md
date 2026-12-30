# Tash AI

An interactive terminal AI chat client packaged alongside a small Tash plugin status widget. It uses Python's standard library only.

## Important: how this works with Tash

Tash's current plugin protocol is a scheduled, one-shot process: Tash sends JSON to the plugin's stdin and expects widget JSON on stdout. It does not provide an interactive terminal session to plugins. Therefore, the dashboard plugin is a status widget, while the actual chat runs as a separate CLI process. This avoids pretending a scheduled widget can behave like a live chat application.

## Requirements

- Python 3.8+
- An API key for an OpenAI-compatible Chat Completions endpoint
- Network access to that endpoint

## Configure

The key is read from an environment variable and is never saved by this program.

### Windows PowerShell

```powershell
$env:TASH_AI_API_KEY = "your-api-key"
# Optional:
$env:TASH_AI_MODEL = "your-model"
$env:TASH_AI_BASE_URL = "https://api.openai.com/v1"
python .\chat.py
```

### Linux / macOS / Termux

```sh
export TASH_AI_API_KEY='your-api-key'
# Optional:
export TASH_AI_MODEL='your-model'
export TASH_AI_BASE_URL='https://api.openai.com/v1'
python3 chat.py
```

Default model: `gpt-4.1-mini`. The selected provider must support the OpenAI Chat Completions API and streaming SSE responses. For another provider, set its compatible base URL and model.

## Chat commands

- Type a message and press Enter to send it.
- `/clear` clears the current conversation.
- `/exit` or Ctrl+C exits.

Conversation history stays in memory and is discarded when the program exits. The API provider receives your prompts and conversation context, so do not send secrets or private information.

## Install the dashboard widget

Copy the `tash-ai/` folder into the directory printed by:

```sh
tash plugins dir
```

Then rescan plugins from Tash (Plugins page, `R`). The widget reports whether an API key is configured. It does not transmit the key.

The chat CLI remains launched directly with `python chat.py`; Tash's current plugin protocol cannot host an interactive chat session.

## Environment variables

| Variable | Purpose |
| --- | --- |
| `TASH_AI_API_KEY` | API key (preferred) |
| `OPENAI_API_KEY` | Fallback API key variable |
| `TASH_AI_BASE_URL` | API base URL, default `https://api.openai.com/v1` |
| `TASH_AI_MODEL` | Model name, default `gpt-4.1-mini` |

No key is stored in plugin.json or config.json.

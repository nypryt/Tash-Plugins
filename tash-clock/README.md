# Tash Clock

A giant digital clock widget for Tash. It renders the local time in a large five-row block font, with the date and local timezone underneath.

## Requirements

- Tash with plugin support
- Python 3.9 or newer
- No third-party Python packages

## Install

1. Copy the `tash-clock` folder into the directory shown by `tash plugins dir`.
2. In Tash, open Plugins and press `R` to rescan.
3. Enable **Tash Clock**.
4. Run it once with `o`, or leave plugin auto-run enabled for periodic refreshes.

The clock uses the computer's local timezone and a 24-hour display.

## Notes

The plugin runs as a normal Tash plugin and returns a dashboard widget. It does not open a separate terminal or require an API key.

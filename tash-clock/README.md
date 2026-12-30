# Tash Clock

A giant digital clock in its own **Clock** module in Tash. The module contains a **Time** tab with the local time rendered in a large five-row block font, plus the date and timezone.

## Requirements

- Tash with plugin extension/module support
- Python 3.9 or newer
- No third-party Python packages

## Install

1. Copy the `tash-clock` folder into the directory shown by `tash plugins dir`.
2. In Tash, open Plugins and press `R` to rescan.
3. Enable **Tash Clock**.
4. Run it once with `o`. With plugin auto-run enabled, Tash refreshes it periodically.
5. Open the separate **Clock** module from Tash navigation, then select its **Time** tab.

The clock uses the computer's local timezone and a 24-hour display. The plugin is configured to refresh every second.

## Notes

The plugin contributes its own module and tab through Tash's plugin extension manifest. It still needs to be enabled on the Plugins page, but the clock display lives in the separate Clock module rather than the Plugins page.

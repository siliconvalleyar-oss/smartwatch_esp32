# Original Source Files Documentation

## Copied from ESP32-C3 version

### `code/src/original_english.h`
English language dictionary strings used in the watch faces and UI. Contains translated strings for menu items, watch face names, and system messages.

### `code/src/original_resources.h`
Watch face bitmap resources including:
- Menu icons (default, alarm, stopwatch, torch, settings, diagnostic, exit, timedate, sleep, sound, games, calc, brightness, invert, anim, volume, rotate, display, sleeptimeout)
- Select bar icons (top and bottom)
- USB icon
- Battery icons (empty, low, high, full)
- Charge icon
- Small font (5x8 pixels)
- Mid font (19x24 pixels)
- Small2 font (11x22 pixels)
- Colon bitmap
- BattIconFull, battIconHigh, battIconLow, battIconEmpty

### `app.js` / `index.html` / `manifest.json` / `styles.css` / `README.md`
Web installer files adapted from the ESP32-C3 version with:
- Updated chip references from "C3" to "C6"
- Updated GPIO references appropriate for C6 wiring
- Same overall design and functionality
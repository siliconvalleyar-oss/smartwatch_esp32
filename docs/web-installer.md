# Web Installer Documentation

## Overview

The web installer allows flashing NWatch firmware to ESP32-C6 WROOM directly from a browser using Web Serial API.

## Files

### `index.html`
Main HTML page containing:
- Hero section with installation prompt
- Install section with ESP Web Tools install-button
- Wiring section with GPIO pin table
- Credits section

### `app.js`
JavaScript handling:
- Language switching (Vietnamese/English)
- Browser Web Serial detection
- Language rendering and i18n

### `manifest.json`
PlatformIO/ESP Web Tools manifest specifying:
- `chipFamily: "ESP32-C6"`
- Firmware parts: bootloader, partitions, OTA selector, application
- Version: `6.7.2`

### `styles.css`
CSS styling with:
- Dark theme (`--bg: #050806`)
- Lime accent color (`--lime: #b7ff35`)
- Responsive grid layout
- Animations (orbit, scan, blink, spin)

### `README.md`
Project documentation with:
- Local running instructions (`python3 -m http.server 4173`)
- GitHub Pages deployment guide
- Firmware 6.7.2 specifications
- Language settings
- Verification commands
- Credits
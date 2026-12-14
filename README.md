# M2Engage Enhancements

A collection of modifications for the Sega Genesis / Mega Drive Mini's stock M2 emulator.

## Features

- Configurable quick-save and quick-load shortcuts.
- Integration with existing save-state slots and thumbnails.
- Native controller mapping extension for additional shoulder buttons.
- Native Squirrel diagnostic logging to stderr.
- Reversible deployment using Linux bind mounts.

## Requirements

- Sega Genesis Mini with Hakchi CE and SSH access.
- Original m2engage executable and resource archives.
- Modified m2-unpacker with archive repackaging support.
- Python 3.

## Status

Quick save/load, slot selection and thumbnail generation successfully tested with 8BitDo M30 2.4 GHz controller.

Broader controller compatibility, slot protection testing, SRAM testing, configuration UI and Hakchi module packaging remain to be completed.

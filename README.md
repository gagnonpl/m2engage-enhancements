# M2Engage Enhancements

Hakchi CE modules for the Sega Genesis / Mega Drive Mini's stock M2 emulator (`m2engage`). Adds configurable controller shortcuts, extended button support and button remapping without requiring RetroArch.

## Modules

### 1. Controller Enhancements

**[Download m2engage_controller_enhancements.hmod](https://github.com/gagnonpl/m2engage-enhancements/releases/latest/download/m2engage_controller_enhancements.hmod)**

Adds a **Controller Configuration** entry to the original Settings menu, bringing together:

- Quick Save and Quick Load shortcuts using a single button or a combination of up to three buttons, including D-pad directions.
- Controller Test for both players, displaying the currently held buttons and their combined M2 input masks.
- Extended button support for compatible controllers, including the 8BitDo M30 and DualShock 3.
- A fix for stuck button inputs from XInput analog triggers.
- System-wide button remapping for supported XInput controllers, affecting both menus and gameplay.
- Per-player in-game button remapping for three and six-button controllers.

| Settings Entry | Main Menu |
|:---:|:---:|
| ![](screenshots/settings.png) | ![](screenshots/main-menu.png) |
| **Button Mapping** | **Controller Test** |
| ![](screenshots/button-mapping.png) | ![](screenshots/controller-test.png) |

#### Quick Save / Quick Load

1. Open **Settings > Controller Configuration** from the main menu.
2. Select **Quick Load (P1)** or **Quick Save (P1)**.
3. Press the desired button or combination of up to three buttons on the Player 1 controller, then release to assign it. Press Menu to cancel.
4. Launch a game and use the assigned shortcuts.

Assignments persist across games and reboots. Quick save and quick load use the original save-state slots, file format and thumbnails, with protection against overwriting locked slots.

The shortcuts operate on the current game's last-used save-state slot. To change the active slot, perform a normal save or load in the original pause menu. Simply highlighting a different slot does not select it for the shortcuts.

Choose combinations that do not interfere with gameplay. The assigned buttons can also retain their normal in-game functions. Menu and other reserved system inputs cannot be assigned. Identical shortcuts, and combinations that are subsets or supersets of one another, are rejected to avoid ambiguity.

#### Controller Test

Displays the buttons currently pressed on both Player 1 and Player 2 controllers, along with their combined M2 input masks. Hold B alone on either controller for approximately one second to return.

#### Extended button support

Enables two otherwise ignored virtual controller buttons in the stock M2 emulator. This is useful for assigning shortcuts without sacrificing the six Genesis face buttons.

| Controller | Additional buttons enabled |
| --- | --- |
| 8BitDo M30 2.4 GHz | L / R |
| Sony DualShock 3 (USB) | L2 / R2 |
| Other compatible controllers | Any buttons translated by Hakchi to virtual Linux event codes `0x126` and `0x127` |

Hakchi already forwards these two event codes through its virtual six-button controller, but stock M2 maps them to zero. An eight-byte data patch maps them to the existing M2 `KEY.L` and `KEY.R` masks instead.

This does not enable buttons discarded by Hakchi or controllers unsupported by the Linux kernel.

#### Button Mapping

Open **Settings > Controller Configuration > Button Mapping** and choose one of the two mapping modes.

**System-wide Mapping (Xbox 360-compatible)**

Changes the translation of the eight action and shoulder buttons (A, B, C, X, Y, Z, L and R) for both menu navigation and gameplay. It is intended for XInput controllers presenting themselves as an Xbox 360 pad (USB VID:PID `045e:028e`), such as the Retro-Bit Wireless 8-Button Arcade Pad connected via USB in XInput mode.

The module also fixes a Hakchi translation bug that caused buttons mapped from analog triggers to remain pressed after release. On the Retro-Bit pad, this affected its C and Z buttons.

1. Select Player 1 or Player 2, depending on which port the controller is connected to.
2. Press each physical button as requested, then confirm the mapping.
3. The frontend restarts automatically to apply the new mapping.

The selected player determines which controller is used to capture the buttons. The resulting mapping is shared by all controllers with the supported USB identity, rather than stored separately for each player. It persists across console reboots. **Restore Defaults** restores the original Xbox 360 mapping while keeping the trigger-release fix.

The D-pad, Start and Menu mappings are not changed. Existing Quick Save/Load assignments retain their logical button names, so you may wish to reassign them after remapping.

**In-game Mapping**

Changes gameplay controls only, independently for each player. Menu navigation (including Confirm and Cancel) and shortcut assignments remain unchanged. This is useful for other compatible controllers, or for customizing gameplay without changing system-wide controls.

Select a player and configure a three- or six-button layout. Press the physical buttons as requested, then confirm the mapping. You can also view the current mapping or restore a player's defaults. These settings persist using the stock emulator's controller configuration.

If you previously configured in-game mapping to compensate for an incorrect XInput layout, you may want to restore the in-game defaults before applying a system-wide remap.

**Storage:** The module builds a local modified resource archive on its first normal boot and requires approximately **107 MiB of free internal storage**. Debug Support is not required.

[Module source](hmods/m2engage_controller_enhancements)

### 2. Debug Support

**[Download m2engage_debug_support.hmod](https://github.com/gagnonpl/m2engage-enhancements/releases/latest/download/m2engage_debug_support.hmod)**

Intended for developers and reverse engineers. Patches M2's native Squirrel print and error callbacks to write to stderr, exposing script diagnostics, exceptions and call stacks in the emulator log.

Connect to the Mini via SSH and monitor the log with:

```sh
tail -f /tmp/.game.log
```

To monitor only diagnostics emitted by these modifications:

```sh
tail -f /tmp/.game.log | grep M2DEV
```

The patch replaces the original internal logging callbacks. It is entirely optional and can coexist with Controller Enhancements.

[Module source](hmods/m2engage_debug_support)

## Installation

- A Sega Genesis / Mega Drive Mini running Hakchi CE.
- A supported stock M2 firmware and Hakchi executable layout (see Compatibility below).
- Sufficient free internal storage for the selected modules.

**Upgrading from version 1.0:** Uninstall the old Quick Save / Quick Load Shortcuts and Extended Button Support modules before installing Controller Enhancements. Debug Support can remain installed.

Download the desired `.hmod` files from the links above, import them into Hakchi CE and install them through **Modules > Install extra modules**. Changes take effect on the next normal boot. The two modules may be installed independently or together.

To remove a module, use **Modules > Uninstall extra modules** in Hakchi CE. Uninstalling Controller Enhancements removes its local resource cache and saved XInput profile. Quick Save/Load assignments, native in-game controller mappings and save states are retained.

When updating Controller Enhancements, uninstall the previous version first to ensure its resource cache is regenerated. To preserve a custom XInput profile, back up `/var/lib/m2controllers/xinput.map` before uninstalling, restore it after installing the updated module, and reboot.

## Compatibility and implementation

These modules target the original Genesis / Mega Drive Mini, not the Mini 2 or third-party emulation cores. They have been developed and tested on a Hakchi CE installation of the Genesis Mini. Other regional firmware revisions have not been verified.

Controller Enhancements verifies the original resource archive pair, the stock M2 executable (or the verified Debug Support-patched image), the Hakchi `sntool` executable and the relevant launch statement in the Hakchi `moon-game` script. Unsupported layouts are rejected rather than patched blindly.

All modifications are applied to writable local copies and exposed through Linux bind mounts. The original firmware partition is never written.

Controller Enhancements uses its own resource archive cache at `/var/lib/m2controllers/cache`. Patched executables and a copy of the launcher are generated in `/tmp/m2controllers` on every boot. A custom XInput mapping is stored as an eight-character permutation in `/var/lib/m2controllers/xinput.map`; applying a new system-wide mapping restarts the frontend automatically. The debug module maintains its independent patched executable at `/var/lib/m2patches/m2engage`, which Controller Enhancements can use as its base.

The modules are designed to coexist with one another, but unsupported third-party executable modifications or competing bind mounts may prevent activation.

### Troubleshooting

If a module does not activate, check its boot log over SSH:

| Module | Boot log |
| --- | --- |
| Controller Enhancements | `/tmp/m2controllers-boot.log` |
| Debug Support | `/tmp/m2logging-boot.log` |

For problems applying a system-wide mapping or restarting the frontend, check `/tmp/m2controllers-launch.log`.

Check available internal storage with `df -h /var/lib` if Controller Enhancements fails to prepare its archive.

To temporarily disable Controller Enhancements without uninstalling it:

```sh
mkdir -p /var/lib/m2controllers
touch /var/lib/m2controllers/disabled
reboot
```

To temporarily disable Debug Support:

```sh
mkdir -p /var/lib/m2patches
touch /var/lib/m2patches/disabled
reboot
```

Remove the corresponding `disabled` file and reboot to re-enable the module.

### Reference firmware checksums

The following MD5 checksums identify the original files used for development:

| File | MD5 |
| --- | --- |
| `m2engage` | `c9ca272ecd5f79e458aa456edab2ef2d` |
| `alldata.bin` | `56cea62c42754b44a6df46f8994d992b` |
| `alldata.psb.m` | `e0073cb473ae8f4c42ddd722b1a78331` |
| `sntool` | `0c39e15f037e90e6db46d905dd46c7f0` |

## Building from source

Each module's source tree is in the [hmods](hmods/) directory. The `.hmod` files are gzip-compressed tar archives. From the repository root, they can be packaged with:

```sh
tar -czf hmods/m2engage_controller_enhancements.hmod -C hmods/m2engage_controller_enhancements .
tar -czf hmods/m2engage_debug_support.hmod -C hmods/m2engage_debug_support .
```

Ensure the shell scripts retain executable permissions. For further development of the Squirrel modifications, the original resource files and a repack-capable build of [m2-unpacker](https://github.com/DanTheMan827/m2-unpacker) can be used. The modules themselves do not require that tool or Python at runtime.

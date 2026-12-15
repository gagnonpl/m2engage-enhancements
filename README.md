# M2Engage Enhancements

A collection of independent Hakchi CE modules for the Sega Genesis / Mega Drive Mini's stock M2 emulator (`m2engage`). 
## Modules

### 1. Quick Save / Quick Load Shortcuts

**[Download m2engage_quicksave_shortcut.hmod](https://github.com/gagnonpl/m2engage-enhancements/releases/latest/download/m2engage_quicksave_shortcut.hmod)**

Adds configurable in-game quick-save and quick-load shortcuts to the stock emulator, without having to open the pause menu.

- New **Shortcut Configuration** entry in the original Settings menu.
- Assign Quick Load and Quick Save independently to a single button or a combination of up to three buttons, including D-pad directions.
- Assignments persist across games and reboots.
- Built-in Controller Test displays the currently held buttons and their combined M2 input mask.
- Uses the original save-state slots, file format and thumbnails, with protection against overwriting locked slots.

| Shortcut Configuration entry | Quick Load and Quick Save configuration |
|:---:|:---:|
| ![](screenshots/settings.png) | ![](screenshots/shortcuts.png) |
| **Button combination assignment** | **Controller Test** |
| ![](screenshots/assignment.png) | ![](screenshots/controller-test.png) |


#### Usage

1. Open **Settings > Shortcut Configuration** from the main menu.
2. Select **Quick Load** or **Quick Save**.
3. Hold the desired button or combination of one to three buttons for approximately one second. Changing the combination restarts the timer; releasing all buttons returns to idle. Press Menu to cancel.
4. Launch a game and use the assigned shortcuts.

Quick save and quick load operate on the current game's last-used save-state slot. To change the active slot, perform a normal save or load in the original pause menu. Simply highlighting a different slot does not select it for the shortcuts.

Choose combinations that do not interfere with gameplay. The assigned buttons can also retain their normal in-game functions. Menu and other reserved system inputs cannot be assigned. Shortcuts can only be triggered using the Player 1 controller.

Extended Button Support (below) is optional but recommended for controllers with additional supported buttons, such as the 8bitdo M30. Debug Support is not required.

**Storage:** The module builds a local modified resource archive on its first normal boot and requires approximately **107 MiB of free internal storage**. It does not modify the native executable.

[Module source](hmods/m2engage_quicksave_shortcut)

### 2. Extended Button Support

**[Download m2engage_extended_buttons.hmod](https://github.com/gagnonpl/m2engage-enhancements/releases/latest/download/m2engage_extended_buttons.hmod)**

Enables two otherwise ignored virtual controller buttons in the stock M2 emulator. This is useful for assigning emulator shortcuts without sacrificing the six Genesis face buttons.

| Controller | Additional buttons enabled |
| --- | --- |
| 8BitDo M30 2.4 GHz | L / R |
| Sony DualShock 3 (USB) | L2 / R2 |
| Other compatible controllers | Any buttons translated by Hakchi to virtual Linux event codes `0x126` and `0x127` |

Hakchi already forwards these two event codes through its virtual six-button controller, but stock M2 maps them to zero. The module applies an eight-byte data patch to map them to the existing M2 `KEY.L` and `KEY.R` masks.

The module does not change Hakchi's physical controller mappings, or enable inputs discarded by Hakchi or unsupported by the Linux kernel. Controllers that do not generate these two virtual codes are unaffected.

[Module source](hmods/m2engage_extended_buttons)

### 3. Debug Support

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

The patch replaces the original internal logging callbacks. It is entirely optional and can coexist with the other two modules.

[Module source](hmods/m2engage_debug_support)

## Installation

- A Sega Genesis / Mega Drive Mini running Hakchi CE.
- A supported stock M2 firmware layout (see Compatibility below).
- Sufficient free internal storage for the selected modules.

Download the desired `.hmod` files from the links above, import them into Hakchi CE and install them through **Modules > Install extra modules**. Changes take effect on the next normal boot. The modules may be installed independently or together.

To remove a module, use **Modules > Uninstall extra modules** in Hakchi CE.

## Compatibility and implementation

These modules target the original Genesis / Mega Drive Mini, not the Mini 2 or third-party emulation cores. They have been developed and tested on a Hakchi CE installation of the Genesis Mini. Other regional firmware revisions have not been verified.

The shortcut module verifies the original resource archive pair. The native patch modules verify the executable layout and the expected bytes in the patch regions. Unsupported layouts are rejected rather than patched blindly.

All modifications are applied to writable local copies and exposed through Linux bind mounts. The original firmware partition is never written. Extended Button Support and Debug Support share a single patched executable at `/var/lib/m2patches/m2engage`; each reverses only the patch bytes it owns when uninstalled. The shortcut module uses its own resource archive cache at `/var/lib/m2enhancements/cache`.

The modules are designed to coexist with one another, but competing third-party bind mounts at the same targets are not supported.

### Troubleshooting

If a module does not activate, check its boot log over SSH:

| Module | Boot log |
| --- | --- |
| Quick Save / Quick Load Shortcuts | `/tmp/m2enhancements-boot.log` |
| Extended Button Support | `/tmp/m2patches-boot.log` |
| Debug Support | `/tmp/m2logging-boot.log` |

Check available internal storage with `df -h /var/lib` if the shortcut module fails to prepare its archive.

To temporarily disable the shortcut module without uninstalling it:

```sh
touch /var/lib/m2enhancements/disabled
reboot
```

To temporarily disable both native patches:

```sh
touch /var/lib/m2patches/disabled
reboot
```

Remove the corresponding `disabled` file and reboot to re-enable the module(s).

### Reference firmware checksums

The following MD5 checksums identify the original files used for development:

| File | MD5 |
| --- | --- |
| `m2engage` | `c9ca272ecd5f79e458aa456edab2ef2d` |
| `alldata.bin` | `56cea62c42754b44a6df46f8994d992b` |
| `alldata.psb.m` | `e0073cb473ae8f4c42ddd722b1a78331` |

## Building from source

Each module's source tree is in the [hmods](hmods/) directory. The `.hmod` files are gzip-compressed tar archives. From the repository root, they can be packaged with:

```sh
tar -czf hmods/m2engage_quicksave_shortcut.hmod -C hmods/m2engage_quicksave_shortcut .
tar -czf hmods/m2engage_extended_buttons.hmod -C hmods/m2engage_extended_buttons .
tar -czf hmods/m2engage_debug_support.hmod -C hmods/m2engage_debug_support .
```

Ensure the shell scripts retain executable permissions. For further development of the Squirrel modifications, the original resource files and a repack-capable build of [m2-unpacker](https://github.com/DanTheMan827/m2-unpacker) are used. The modules themselves do not require that tool or Python at runtime.

---
Name: M2Engage Controller Enhancements
Creator: Luke Gagnon
Version: 2.1
Category: Sega Genesis Mini
Project page: <https://github.com/gagnonpl/m2engage-enhancements>
---

Adds **Controller Configuration** to the Settings menu of the stock
Genesis / Mega Drive Mini emulator. Includes:

- Quick Save and Quick Load shortcuts (one to three buttons on player 1
  controller)
- Controller Test for both players
- Extended button support (M30 L/R, DualShock 3 L2/R2, and other buttons
  translated by Hakchi to Linux event codes 0x126 and 0x127)
- Fix for stuck XInput analog-trigger button inputs
- System-wide eight-button remapping for XInput controllers using the
  Xbox 360 VID:PID 045e:028e (e.g. Retro-Bit 8-button wireless arcade pad
  in USB XInput mode). Changes menu and in-game controls
- Per-player in-game button mapping for three- and six-button pads

Quick Save/Load shortcuts use the last selected save slot.
Applying a system-wide mapping for XInput controller restarts the emulator,
and the mapping is retained across reboots.

Boot log: `/tmp/m2controllers-boot.log`  
Frontend restart log: `/tmp/m2controllers-launch.log`  
XInput profile: `/var/lib/m2controllers/xinput.map`  
Force disable: `touch /var/lib/m2controllers/disabled; reboot`

![Settings Entry](https://raw.githubusercontent.com/gagnonpl/m2engage-enhancements/master/screenshots/settings.png)
![Main Menu](https://raw.githubusercontent.com/gagnonpl/m2engage-enhancements/master/screenshots/main-menu.png)
![Button Mapping](https://raw.githubusercontent.com/gagnonpl/m2engage-enhancements/master/screenshots/button-mapping.png)
![Controller Test](https://raw.githubusercontent.com/gagnonpl/m2engage-enhancements/master/screenshots/controller-test.png)

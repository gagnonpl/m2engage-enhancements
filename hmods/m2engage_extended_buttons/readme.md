---
Name: M2Engage Extended Button Support
Creator: Luke Gagnon
Version: 1.0
Category: Sega Genesis Mini
Project page: <https://github.com/gagnonpl/m2engage-enhancements>
---

Enables two otherwise ignored virtual controller buttons in the stock
Genesis / Mega Drive Mini M2 emulator (M30 L/R, DualShock 3 L2/R2,
and any other buttons mapped by Hakchi to Linux event codes
0x126 and 0x127).

Only supports the currently verified M2 executable layout. Does not add
shortcut UI or change Hakchi controller translation.

Installation prepares a local executable on the first normal boot.  
Shared writable executable: /var/lib/m2patches/m2engage  
Boot log: /tmp/m2patches-boot.log  
Force disable: touch /var/lib/m2patches/disabled; reboot  
Uninstall reverses only the owned eight bytes. If unrelated changes remain,
the shared copy and loader remain active; if verification fails, the copy
is preserved but the loader is removed. Original firmware is never written.

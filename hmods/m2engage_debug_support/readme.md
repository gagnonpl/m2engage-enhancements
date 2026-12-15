---
Name: M2Engage Debug Support
Creator: Luke Gagnon
Version: 1.0
Category: Sega Genesis Mini
Project page: <https://github.com/gagnonpl/m2engage-enhancements>
---

Redirects M2's native Squirrel print and error callbacks to stderr,
visible in /tmp/.game.log. Replaces the original internal log callbacks.
For development and troubleshooting.

Boot log: /tmp/m2logging-boot.log  
Game log: tail -f /tmp/.game.log  
Force disable all shared native patches:
    touch /var/lib/m2patches/disabled; reboot


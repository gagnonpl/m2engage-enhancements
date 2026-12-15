Name: M2Engage Enhancements (local payload)
Category: Sega Genesis Mini
Version: 0.1

Automatically mounts the locally built M2Engage patches at startup.
Requires /var/lib/m2dev/{m2engage_debug,alldata.bin,alldata.psb.m,payload.md5}.
No original firmware or ROMs are included. The payload stays in place when
this module is uninstalled. Reboot to remove active bind mounts.
Touch /var/lib/m2dev/disabled and reboot to skip activation.
Boot diagnostics: /tmp/m2dev-boot.log.

#!/bin/sh
# Preserve the Hakchi launcher, including RetroArch handling and shutdown
# detection. Wrap its single M2 launch statement, not its stop procedure.
set -eu
[ "$#" = 2 ] || exit 2
[ ! -e "$2" ] && [ ! -L "$2" ] || exit 1
awk -v from='cd "${GAME_HOME}" && PATH="${GAME_HOME}:${PATH}" "${PROC}" >> "${LOG_FILE}" 2>&1' \
    -v to='  cd "${GAME_HOME}" && PATH="${GAME_HOME}:${PATH}" /bin/sh /etc/m2controllers/launch.sh "${PROC}" >> "${LOG_FILE}" 2>&1' '
    { line=$0; sub(/^[[:space:]]*/, "", line)
      if (line==from) { print to; count++ } else print }
    END { if (count!=1) exit 1 }
' "$1" > "$2" || { rm -f "$2"; echo 'M2CONTROLLERS: unrecognized moon-game launcher' >&2; exit 1; }
chmod 755 "$2"

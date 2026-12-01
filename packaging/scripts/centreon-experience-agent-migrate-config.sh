#!/bin/sh
# Pre-install, shared by the base package and every plugin package.
#
# Moves the configuration left by the former quanta-agent-* packages from
# /etc/quanta to /etc/centreon-experience-agent before the new files are
# unpacked, so the package manager finds the existing (possibly customised)
# files and keeps them:
#   - rpm (config|noreplace): the existing file is kept, the packaged one is
#     written as .rpmnew
#   - deb (conffile): dpkg asks whether to keep the existing file or install
#     the packaged one (default: keep)
#
# Any package may run first (apt does not order unpacks by dependency), so
# every package moves everything. Files already present at the new location
# are never overwritten, which also makes the script safe to run several times.

OLD=/etc/quanta
NEW=/etc/centreon-experience-agent

[ -d "$OLD" ] || exit 0

mkdir -p "$NEW/modules.d"

if [ -f "$OLD/agent.yml" ] && [ ! -e "$NEW/agent.yml" ]; then
  mv "$OLD/agent.yml" "$NEW/agent.yml"
  # The former config points to the former module and runtime locations, and
  # runs the agent and owns its socket as the former quanta-agent user
  sed -i \
    -e 's#/usr/lib/quanta/modules#/usr/lib/centreon-experience-agent/modules#g' \
    -e 's#/etc/quanta/modules\.d#/etc/centreon-experience-agent/modules.d#g' \
    -e 's#\(/var\)\{0,1\}/run/quanta\([/"[:space:]]\|$\)#/run/centreon-experience-agent\2#g' \
    -e 's#^\([[:space:]]*user:[[:space:]]*"\{0,1\}\)quanta-agent\("\{0,1\}[[:space:]]*\)$#\1centreon-experience-agent\2#' \
    "$NEW/agent.yml"
fi

for f in "$OLD"/modules.d/*.yml; do
  [ -f "$f" ] || continue
  dst="$NEW/modules.d/$(basename "$f")"
  [ -e "$dst" ] || mv "$f" "$dst"
done

exit 0

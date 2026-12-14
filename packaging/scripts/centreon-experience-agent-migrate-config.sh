#!/bin/sh
# Post-install, shared by every plugin package.
#
# Moves the module configurations left by the former quanta-agent-* packages
# from /etc/quanta/modules.d to /etc/centreon-experience-agent/modules.d (the
# base package's postinstall moves agent.yml).
#
# This runs after the package manager has installed the new files, never
# before: a file it finds at the new location before unpacking is one it does
# not know, so
#   - dpkg asks whether to keep it or install the packaged one, which stops a
#     non-interactive upgrade (apt, Ansible, unattended-upgrades)
#   - rpm sets it aside as .rpmorig and installs the packaged one, which loses
#     the configuration
# Overwriting the packaged file afterwards makes it a locally modified
# configuration file, which both keep on later upgrades.
#
# Only files already in place at the new location are moved. dpkg puts a
# package's configuration files there when it configures the package, so each
# plugin's file is moved by its own postinstall at the latest, whatever order
# the packages are configured in. The files of plugins that are not installed
# stay in /etc/quanta.

OLD=/etc/quanta/modules.d
NEW=/etc/centreon-experience-agent/modules.d

if [ -d "$OLD" ]; then
  for f in "$OLD"/*.yml; do
    [ -f "$f" ] || continue
    dst="$NEW/$(basename "$f")"
    [ -f "$dst" ] || continue
    if [ "$(cat "$f")" = "$(cat "$dst")" ]; then
      # Unchanged: keep the packaged file, which the package manager then
      # still sees as unmodified
      rm -f "$f"
    else
      mv -f "$f" "$dst"
    fi
  done
  rmdir "$OLD" /etc/quanta > /dev/null 2>&1 ||:
fi

# Varnish plugin: the agent user must be in the varnish group
if [ -e /usr/lib/centreon-experience-agent/modules/varnish.so ] && \
   getent group varnish > /dev/null 2>&1 && \
   getent passwd centreon-experience-agent > /dev/null 2>&1; then
  usermod -aG varnish centreon-experience-agent ||:
fi

exit 0

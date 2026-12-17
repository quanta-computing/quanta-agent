#!/bin/sh
# deb only: postinst of the quanta-agent-base transitional package, which apt
# configures after centreon-experience-agent-base.
#
# The quanta-agent-base package it upgrades is not purged, so its postrm never
# deletes the former quanta-agent user, and its /run/quanta runtime directory
# may be left behind. The agent now runs as centreon-experience-agent from
# /run/centreon-experience-agent: clean both up.
#
# rpm needs none of this: the obsoleted quanta-agent-base is erased, and its
# own scripts delete the user and the directory.

if getent passwd quanta-agent > /dev/null 2>&1; then
  userdel quanta-agent ||:
fi
if getent group quanta-agent > /dev/null 2>&1; then
  groupdel quanta-agent ||:
fi

rm -rf /run/quanta

# The packages from apt.quanta.io shipped a SysV init script, a conffile that
# dpkg leaves in place (and the boot links to it) when the package no longer
# ships it. The agent now runs as centreon-experience-agent.service, which the
# base package has started already.
if [ -e /etc/init.d/quanta-agent ]; then
  rm -f /etc/init.d/quanta-agent
  update-rc.d quanta-agent remove > /dev/null 2>&1 ||:
fi

# The former quanta-agent.service unit file is gone, as well as the one
# systemd generated from the init script
systemctl daemon-reload ||:

exit 0

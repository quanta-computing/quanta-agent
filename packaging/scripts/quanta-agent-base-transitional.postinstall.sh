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

# The former quanta-agent.service unit file is gone
systemctl daemon-reload ||:

exit 0

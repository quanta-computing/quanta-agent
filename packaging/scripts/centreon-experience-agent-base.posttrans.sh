#!/bin/sh
# Undoes what the scripts of the former quanta-agent-base package do when it
# is replaced, since they run after this package is installed:
#
# - rpm: posttrans of centreon-experience-agent-base. rpm installs the new
#   package first and removes the obsoleted quanta-agent-base last; its
#   preun/postun then stop the service and delete the quanta-agent user.
# - deb: postinst of the quanta-agent-base transitional package, which apt
#   configures after centreon-experience-agent-base. The prerm of the
#   quanta-agent-base package it upgrades stops the service.

getent group quanta-agent > /dev/null || groupadd -r quanta-agent
getent passwd quanta-agent > /dev/null || \
  useradd -r -g quanta-agent -d /var/run/quanta -s /sbin/nologin \
  -c "Quanta agent" quanta-agent

if systemctl is-enabled --quiet quanta-agent.service 2> /dev/null; then
  systemctl restart quanta-agent.service ||:
fi

exit 0

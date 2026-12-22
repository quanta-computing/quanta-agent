#!/bin/sh

case "$1" in
  purge|0) ;;
  *) exit 0 ;;
esac

rm -Rf /run/centreon-experience-agent

# deb: agent.yml is created by the postinstall rather than shipped as a
# conffile, so dpkg does not delete it on purge (rpm keeps it as .rpmsave
# instead, being a config file there)
if [ "$1" = purge ]; then
  rm -f /etc/centreon-experience-agent/agent.yml
  rmdir /etc/centreon-experience-agent/modules.d /etc/centreon-experience-agent > /dev/null 2>&1 ||:
fi

if getent passwd centreon-experience-agent > /dev/null 2>&1; then
  userdel centreon-experience-agent
fi
if getent group centreon-experience-agent > /dev/null 2>&1; then
  groupdel centreon-experience-agent
fi

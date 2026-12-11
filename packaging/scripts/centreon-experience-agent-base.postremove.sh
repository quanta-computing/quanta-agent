#!/bin/sh

case "$1" in
  purge|0) ;;
  *) exit 0 ;;
esac

rm -Rf /run/centreon-experience-agent

if getent passwd centreon-experience-agent > /dev/null 2>&1; then
  userdel centreon-experience-agent
fi
if getent group centreon-experience-agent > /dev/null 2>&1; then
  groupdel centreon-experience-agent
fi

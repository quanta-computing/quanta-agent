#!/bin/sh

# Only on a real removal: on upgrade, the new version's postinstall has already
# restarted the service (rpm runs this script after it).
case "$1" in
  remove|0) systemctl stop centreon-experience-agent.service ||: ;;
esac

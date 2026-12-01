#!/bin/sh

if [ -f /usr/share/debconf/confmodule ]; then
  . /usr/share/debconf/confmodule
  db_version 2.0 || [ $? -lt 30 ]
fi

HOSTID=$(ip link | grep link/ether | head -1 | awk '{print $2}' | tr -d ':')
if [ -f /etc/centreon-experience-agent/agent.yml ]; then
  sed -i "s/__YOUR_HOSTID__/$HOSTID/" /etc/centreon-experience-agent/agent.yml

  if [ -f /usr/share/debconf/confmodule ]; then
    db_get quanta-agent/quanta_token
    TOKEN="$RET"
    if [ -n "$TOKEN" ]; then
      sed -i "s/__YOUR_QUANTA_TOKEN__/$TOKEN/" /etc/centreon-experience-agent/agent.yml
    fi
  fi
fi

getent group centreon-experience-agent > /dev/null || groupadd -r centreon-experience-agent
getent passwd centreon-experience-agent > /dev/null || \
  useradd -r -g centreon-experience-agent -d /run/centreon-experience-agent -s /sbin/nologin \
  -c "Centreon Experience agent" centreon-experience-agent
if [ ! -d /run/centreon-experience-agent ]; then
  mkdir /run/centreon-experience-agent
  chown centreon-experience-agent:centreon-experience-agent /run/centreon-experience-agent
fi

# Upgrade from the former quanta-agent packages: their service is still
# running, and both agents would push metrics until it goes away
systemctl stop quanta-agent.service > /dev/null 2>&1 ||:
systemctl disable quanta-agent.service > /dev/null 2>&1 ||:

systemctl daemon-reload ||:
systemctl unmask centreon-experience-agent.service ||:
systemctl preset centreon-experience-agent.service ||:
systemctl enable centreon-experience-agent.service ||:
systemctl restart centreon-experience-agent.service ||:

if [ -f /usr/share/debconf/confmodule ]; then
  db_stop
fi

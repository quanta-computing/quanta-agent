#!/bin/sh

if [ -f /usr/share/debconf/confmodule ]; then
  . /usr/share/debconf/confmodule
  db_version 2.0 || [ $? -lt 30 ]
fi

# Prints the MAC address, without ':', of the network interface with the
# lowest index that has a real one, or nothing. With "physical", only
# considers interfaces backed by a device (NIC, virtio, netvsc...), which
# leaves out lo, gretap0, bridges, bonds, veth, tun...
#
# Reads sysfs rather than `ip link`, which is not installed everywhere, and
# skips the null addresses that some virtual interfaces have (gretap0 once
# the GRE module is loaded): every such host would get the same hostid.
first_mac() {
  for dir in /sys/class/net/*; do
    [ -r "$dir/ifindex" ] && [ -r "$dir/address" ] || continue
    if [ "$1" = physical ]; then
      [ -e "$dir/device" ] || continue
    fi
    echo "$(cat "$dir/ifindex") $(cat "$dir/address")"
  done | sort -n | while read -r _ addr; do
    mac=$(echo "$addr" | tr -d ':' | tr 'A-F' 'a-f')
    case "$mac" in
      *[!0-9a-f]*) continue ;;
    esac
    # Only Ethernet-like 6-byte addresses, neither null nor broadcast
    [ ${#mac} -eq 12 ] || continue
    [ "$mac" = 000000000000 ] && continue
    [ "$mac" = ffffffffffff ] && continue
    echo "$mac"
    break
  done
}

# Prints a 12 hex digit identifier of this host: the MAC address of its first
# physical interface, else the start of its systemd machine ID, else the MAC
# address of any of its interfaces. Prints nothing if none is available: the
# agent then uses the cloud instance ID, when there is one.
compute_hostid() {
  id=$(first_mac physical)
  if [ -z "$id" ] && [ -r /etc/machine-id ]; then
    # 32 hex digits once initialised ("uninitialized" or empty before)
    id=$(tr -d '[:space:]' < /etc/machine-id | cut -c1-12)
    case "$id" in
      *[!0-9a-f]* | 000000000000) id= ;;
    esac
    [ ${#id} -eq 12 ] || id=
  fi
  [ -n "$id" ] || id=$(first_mac any)
  echo "$id"
}

HOSTID=$(compute_hostid)
if [ -f /etc/centreon-experience-agent/agent.yml ]; then
  sed -i "s/__YOUR_HOSTID__/$HOSTID/" /etc/centreon-experience-agent/agent.yml

  # Former packages wrote a null hostid on hosts with gretap0 (all of them
  # showed up as one server), or an empty one where `ip` was missing (the
  # server then rejects the agent with "Invalid hostid"). Give them their own.
  # Matches: hostid:, hostid: "", hostid: '', hostid: 000000000000, quoted
  # or not.
  if [ -n "$HOSTID" ]; then
    sed -i -E "s/^hostid:[[:space:]]*([\"']?)(0{12})?\1[[:space:]]*$/hostid: $HOSTID/" \
      /etc/centreon-experience-agent/agent.yml
  fi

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

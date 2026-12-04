#!/bin/sh

if getent group varnish > /dev/null 2>&1 && getent passwd centreon-experience-agent > /dev/null 2>&1; then
  usermod -aG varnish centreon-experience-agent || true
fi

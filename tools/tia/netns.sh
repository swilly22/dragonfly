#!/usr/bin/env bash
# Runs a command in a network namespace of its own (its own loopback, MTU as CI sets it), so tests
# run side by side can all bind the same ports. Needs CAP_SYS_ADMIN; without it ($TIA_NETNS=off),
# runs the command as is.
if [ "${TIA_NETNS:-on}" = off ]; then exec "$@"; fi
exec unshare --net -- bash -c 'ip link set dev lo mtu 9000 up && exec "$@"' netns "$@"

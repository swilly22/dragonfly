#!/usr/bin/env bash
# Runs a command in namespaces of its own, so tests run side by side don't share state: a mount
# namespace with a private /tmp (the regression tests keep their logs and data under /tmp) and,
# unless $TIA_NETNS=off, a network namespace (its own loopback, MTU as CI sets it) so they can all
# bind the same ports. Needs CAP_SYS_ADMIN; $TIA_NS=off runs the command as is.
if [ "${TIA_NS:-on}" = off ]; then exec "$@"; fi
net=--net; [ "${TIA_NETNS:-on}" = off ] && net=
mkdir -p "${TIA_WORK:-/var/tmp}"
priv=$(mktemp -d "${TIA_WORK:-/var/tmp}/tmp.XXXXXX") || exit 1
TMPDIR=/tmp unshare --mount $net -- bash -c '
  mount --bind "$0" /tmp || exit 1
  [ -z "$1" ] || ip link set dev lo mtu 9000 up || exit 1
  shift; exec "$@"' "$priv" "$net" "$@"
rc=$?
rm -rf "$priv"
exit $rc

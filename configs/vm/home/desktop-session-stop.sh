#!/bin/bash
# Kill what is left of this desktop's logind session scope.
#
# PAMName=login moves every process the session starts into
# user.slice/user-1001.slice/session-<id>.scope, which is NOT inside
# desktop-session.service's own cgroup. A unit stop therefore leaves xfwm4,
# xfce4-panel, Thunar, ssh-agent and xiccd running in the old scope, and logind
# keeps the session in State=closing forever. Each restart then leaks one
# session and its processes: thirteen sessions and five stale xfce-polkit
# processes accumulated before this file existed.
#
# `loginctl terminate-session` does not clear that state here (the session is
# already closing and its scope outlives it); writing to cgroup.kill does.
# cgroup.kill is root-only, which is why the unit runs this with `+`.
#
# RuntimeDirectory holds the id the session recorded at startup, so this never
# touches a session that is not ours.
set -u
id_file="${RUNTIME_DIRECTORY:-/run/desktop-session}/session-id"
[ -r "$id_file" ] || {
  logger -t desktop-session "stop: no session id at $id_file; nothing to clear"
  exit 0
}
sid="$(cat "$id_file" 2>/dev/null)"
case "$sid" in
'' | *[!0-9]*)
  logger -t desktop-session "stop: unusable session id '$sid' in $id_file"
  exit 0
  ;;
esac
scope="/sys/fs/cgroup/user.slice/user-$(id -u ubuntu).slice/session-$sid.scope"
[ -d "$scope" ] || exit 0

if ! echo 1 >"$scope/cgroup.kill" 2>/dev/null; then
  # Reported, not swallowed: a silent failure here is a leaking session.
  logger -t desktop-session "stop: could not write $scope/cgroup.kill (scope left behind)"
  exit 1
fi

# Confirm it actually died. cgroup.kill is asynchronous: the write returns as
# soon as the signal is queued, so the processes can still be listed for a
# moment afterwards. Poll the line count directly — `[ -s file ]` cannot be
# used here because cgroup pseudo-files always report a size of 0.
left=1
for _ in 1 2 3 4 5 6 7 8 9 10; do
  left="$(wc -l <"$scope/cgroup.procs" 2>/dev/null | tr -d ' ')"
  case "${left:-1}" in '' | *[!0-9]*) left=1 ;; esac
  [ "$left" -eq 0 ] && break
  sleep 1
done
if [ "$left" -ne 0 ]; then
  logger -t desktop-session "stop: session $sid still has $left process(es) after cgroup.kill"
  exit 1
fi
logger -t desktop-session "stopped session $sid (scope cleared)"
exit 0

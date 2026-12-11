#!/bin/sh
# SPDX-FileCopyrightText: 2026 MakrisJr
# SPDX-License-Identifier: GPL-3.0-only
#
# Asks every Akonadi calendar source (Google, CalDAV, .ics links and files, ...)
# to sync now, then waits until they have finished. The widget only displays
# what Akonadi has already synced, so this is what makes new events appear.
#
# Run by SyncHelper.qml as `sh sync-calendars.sh`, so it needs no exec bit.
#
# Exit status: 0 done, 1 no calendar sources found, 2 Akonadi or a D-Bus tool
# is not available, 3 a calendar source reported an error.

set -u

# How long to wait for sources to finish before giving up, in seconds.
TIMEOUT=60

QDBUS=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus) || {
    echo "qdbus not found" >&2
    exit 2
}

# am <method> [args...]: call a method of Akonadi's agent manager.
am() {
    method=$1
    shift
    "$QDBUS" org.freedesktop.Akonadi.Control /AgentManager \
        "org.freedesktop.Akonadi.AgentManager.$method" "$@"
}

instances=$(am agentInstances) || {
    echo "Akonadi is not running" >&2
    exit 2
}

# Keep the resources that provide calendar events. Their agent type is the
# instance name without the trailing _<number>.
sources=""
for id in $instances; do
    type=$(echo "$id" | sed -E 's/_[0-9]+$//')
    am agentCapabilities "$type" 2>/dev/null | grep -qx Resource || continue
    am agentMimeTypes "$type" 2>/dev/null \
        | grep -qx application/x-vnd.akonadi.calendar.event || continue
    sources="$sources $id"
done

if [ -z "$sources" ]; then
    echo "No calendar sources in Akonadi" >&2
    exit 1
fi

for id in $sources; do
    am agentInstanceSynchronize "$id"
done

# The sources flip to "Running" a moment after the request, so give them a
# head start, then wait until none of them is running (status 1).
sleep 1
waited=1
while [ "$waited" -lt "$TIMEOUT" ]; do
    running=0
    for id in $sources; do
        [ "$(am agentInstanceStatus "$id")" = 1 ] && running=1
    done
    [ "$running" = 0 ] && break
    sleep 1
    waited=$((waited + 1))
done

# 2 = broken (e.g. no network), 3 = not configured.
for id in $sources; do
    case $(am agentInstanceStatus "$id") in
        2 | 3)
            msg=$(am agentInstanceStatusMessage "$id")
            echo "$id: ${msg:-reported an error}" >&2
            exit 3
            ;;
    esac
done
exit 0

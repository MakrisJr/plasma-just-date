#!/bin/sh
# SPDX-FileCopyrightText: 2026 MakrisJr
# SPDX-License-Identifier: GPL-3.0-only
#
# Installs (or upgrades) the widget for the current user from this checkout.
# Plasma caches widget code, so after an upgrade restart Plasma to see changes:
#   systemctl --user restart plasma-plasmashell

set -eu

cd "$(dirname "$0")"

if kpackagetool6 -t Plasma/Applet -s io.github.makrisjr.justdate >/dev/null 2>&1; then
    kpackagetool6 -t Plasma/Applet -u package
else
    kpackagetool6 -t Plasma/Applet -i package
fi

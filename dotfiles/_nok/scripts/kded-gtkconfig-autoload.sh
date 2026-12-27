#!/bin/sh
set -eu

# Stop kded6 from autoloading; explicitly loaded in ~/.config/autostart/kde-gtkconfig.desktop
command -v kwriteconfig6 >/dev/null 2>&1 || exit 0
kwriteconfig6 --file kded5rc --group Module-gtkconfig --key autoload --type bool false

#!/bin/sh
set -e
set -- $(pacman -Sg gnome | awk '{print $2}' | grep -v '^gnome-calendar$')
sudo pacman -S --needed "$@"

#!/bin/sh
set -e
pacman -Sg gnome | awk '{print $2}' | grep -v '^gnome-calendar$' | xargs sudo pacman -S --needed

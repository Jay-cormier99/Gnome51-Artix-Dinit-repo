#!/bin/sh
# GNOME + GDM on Artix (dinit), using ilikehamradio's signed packages.
# Start from KDE Plasma + SDDM. Run as your normal user. Reboot when it finishes.
set -eu
[ "$(id -u)" -ne 0 ] || { echo "Run as your normal user." >&2; exit 1; }

# Trust ilikehamradio's repository key. Verify the fingerprint independently.
curl -fsSL https://raw.githubusercontent.com/ilikehamradio/gnome-artix-packages/master/gnome-artix.asc -o /tmp/gnome-artix.asc
sudo pacman-key --add /tmp/gnome-artix.asc
sudo pacman-key --lsign-key 95344B0F9B714C4C41178FCCC43771DEC5DBD0EF
rm -f /tmp/gnome-artix.asc

# Add their repo above [system] so it takes precedence over Artix's same-named packages.
[ -f /etc/pacman.conf.bak ] || sudo cp /etc/pacman.conf /etc/pacman.conf.bak
grep -q '^\[gnome-artix\]' /etc/pacman.conf || \
  sudo sed -i '/^\[system\]$/i [gnome-artix]\nSigLevel = Required\nServer = https://github.com/ilikehamradio/gnome-artix-packages/releases/download/stable' /etc/pacman.conf

# Install GNOME, GDM, the session leader, and GDM support from that repo.
# This replaces the old gnome-session-sysvinit repack and manual greeter accounts.
# Note: a full system upgrade; GNOME major upgrades may wait for ilikehamradio builds.

sudo pacman -Sy

# Resolve the Artix geocode-glib transition before installing GNOME.
if pacman -Q | grep -q '^geocode-glib-2 '; then
  sudo pacman -Rdd geocode-glib-2
fi
if pacman -Q | grep -q '^geocode-glib-common '; then
  sudo pacman -Rdd geocode-glib-common
fi
sudo pacman -S --needed geocode-glib

sudo pacman -S --needed gnome gdm gdm-dinit gdm-artix-support

# Settings and Files must start inside the login session (Settings will not unlock otherwise).
# Review after replay: gdm-artix-support's session bus may make these redundant.
mkdir -p "$HOME/.local/share/applications"
for app in org.gnome.Settings.desktop org.gnome.Nautilus.desktop; do
    [ -f "/usr/share/applications/$app" ] || continue
    sed 's/^DBusActivatable=true/DBusActivatable=false/' "/usr/share/applications/$app" \
        > "$HOME/.local/share/applications/$app"
done

# The GTK4 stylesheet from the Plasma setup overrides dark mode and accent colours
css="$HOME/.config/gtk-4.0/gtk.css"
if [ -f "$css" ] && grep -q 'GTK NAMED COLORS' "$css"; then
    mv "$css" "$css.kde"
fi

dbus-run-session -- gsettings set org.gnome.shell always-show-log-out true

# Swap display managers at next boot only
sudo dinitctl --offline disable sddm || true
[ -e /etc/dinit.d/boot.d/gdm ] || sudo dinitctl --offline enable gdm

# Printing / discovery
sudo pacman -S --needed cups cups-filters cups-dinit avahi avahi-dinit
[ -e /etc/dinit.d/boot.d/cupsd ] || sudo dinitctl --offline enable cupsd
[ -e /etc/dinit.d/boot.d/avahi-daemon ] || sudo dinitctl --offline enable avahi-daemon

# Essential GNOME support packages
sudo pacman -S --needed \
  gvfs gvfs-smb gvfs-mtp gvfs-gphoto2 gvfs-afc gvfs-dnssd gvfs-nfs gvfs-onedrive gvfs-wsdd \
  gnome-keyring gnome-menus xdg-desktop-portal-gnome xdg-user-dirs xdg-user-dirs-gtk \
  esettingsd

# Audio stack (PipeWire + WirePlumber)
sudo pacman -S --needed \
  pipewire pipewire-alsa pipewire-pulse \
  pipewire-dinit pipewire-pulse-dinit \
  wireplumber wireplumber-dinit
# Optional for newer hardware:
# sudo pacman -S --needed sof-firmware

# Extra locales for GNOME's region list (Artix defaults to en_US only).
locale -a | grep -q '^en_GB\.utf8$' || sudo localedef -i en_GB -f UTF-8 en_GB.UTF-8
locale -a | grep -q '^fr_FR\.utf8$' || sudo localedef -i fr_FR -f UTF-8 fr_FR.UTF-8
locale -a | grep -q '^en_CA\.utf8$' || sudo localedef -i en_CA -f UTF-8 en_CA.UTF-8
locale -a | grep -q '^fr_CA\.utf8$' || sudo localedef -i fr_CA -f UTF-8 fr_CA.UTF-8

# Initialize user directories for the account running this script
xdg-user-dirs-update

# Also initialize them for each user at their first GNOME login
sudo install -d /etc/xdg/autostart
sudo tee /etc/xdg/autostart/xdg-user-dirs-update.desktop >/dev/null <<'EOF'
[Desktop Entry]
Type=Application
Name=Initialize user directories
Exec=xdg-user-dirs-update
Terminal=false
NoDisplay=true
EOF

echo "Done. Reboot."

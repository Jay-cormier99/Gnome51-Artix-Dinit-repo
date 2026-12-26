#!/bin/sh
# GNOME 51 + GDM on Artix (dinit). Start from KDE Plasma + SDDM.
# Run as your normal user. Reboot when it finishes.
set -eu
trap 'rm -rf "${build:-}"' EXIT
[ "$(id -u)" -ne 0 ] || { echo "Run as your normal user." >&2; exit 1; }

sudo pacman -S --needed base-devel gnome-shell gnome-session gnome-settings-daemon gnome-control-center malcontent

# Session helper, repackaged: no gdm conflict, DISPLAY fix built in
pkg=gnome-session-sysvinit
v=$(pacman -Si $pkg | awk '/^Version/{print $3}')
if [ "$(pacman -Q $pkg 2>/dev/null)" != "$pkg $v.1" ]; then
    sudo pacman -Sw $pkg
    build=$(mktemp -d)
    cp "/var/cache/pacman/pkg/$pkg-$v-x86_64.pkg.tar.zst" "$build/"
    cat > "$build/PKGBUILD" <<PKG
pkgname=$pkg
pkgver=${v%-*}
pkgrel=${v##*-}.1
arch=(x86_64)
license=(GPL-2.0-or-later)
depends=(bash libgcc elogind glib2)
provides=(gnome-session-leader)
source=($pkg-$v-x86_64.pkg.tar.zst)
sha256sums=(SKIP)
options=(!strip)
PKG
    cat >> "$build/PKGBUILD" <<'PKG'
package() {
    cp -a "$srcdir/usr" "$pkgdir/"
    f="$pkgdir/usr/lib/gnome-session-start"
    sed -i 's|\[ -S "\$_f" \] && export DISPLAY=|[ -S "$_f" ] \&\& [ -O "$_f" ] \&\& export DISPLAY=|' "$f"
    grep -qF '[ -O "$_f" ] && export DISPLAY=' "$f"
}
PKG
    (cd "$build" && makepkg -si)
fi

sudo pacman -S --needed gdm

# GDM greeter accounts need individual writable homes under /var/lib/gdm.
# GDM 51 resets /var/lib/gdm itself; a shared home breaks dconf settings.
sudo mkdir -p /var/lib/gdm
for u in gdm-greeter gdm-greeter-2 gdm-greeter-3 gdm-greeter-4; do
    home="/var/lib/gdm/$u"
    if id "$u" >/dev/null 2>&1; then
        sudo usermod -d "$home" "$u"
    else
        sudo useradd -r -g gdm -M -d "$home" -s /usr/bin/nologin "$u"
    fi
    sudo mkdir -p "$home"
    sudo chown "$u":gdm "$home"
    sudo chmod 755 "$home"
done

# Settings and Files must start inside the login session (Settings will not unlock otherwise)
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
sudo pacman -S --needed gdm-dinit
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

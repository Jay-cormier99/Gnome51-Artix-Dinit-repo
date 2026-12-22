# GNOME 51 on Artix (dinit)

Updated 2026-12-22. Status: **GNOME Wayland session starts** (on a VM clone). Features not yet tested.

## Recipe

Start: Artix dinit + KDE Plasma (Wayland), fully updated, SDDM. Clone the VM first.

    sudo pacman -S gnome-shell gnome-session gnome-settings-daemon gnome-control-center
    sudo pacman -S gnome-session-sysvinit

Reboot, choose GNOME in SDDM. No package builds or patches.

## Why the second package is needed

Without it the login loops back to SDDM:

    gnome-session: Failed to exec gnome-session-init-worker: No such file or directory

`gnome-session-sysvinit` (galaxy, 50.0.20260410-2, from Porteus) provides gnome-session-init-worker,
gnome-session-ctl, gnome-session-start and gnome-session-stop. It conflicts with `gdm`, so SDDM stays.

## Observed process tree

- sddm-helper -> gnome-session -> gnome-session-init-worker -> gnome-session-start (bash)
- gnome-session-start -> gnome-session-service, gnome-session-ctl, gnome-shell, gsd-*
- userspawn's `dinit --user`: D-Bus, PipeWire, portals and other helpers
- A second gsd-printer runs with parent PID 1 (not investigated)

## Next

1. Clone this state as a checkpoint.
2. Feature checks: terminal, Settings pages, file chooser, screen share, polkit prompt,
   audio, network, lock, suspend, logout, reboot, shutdown.
3. Replay the recipe on a fresh clone.
4. Read /usr/lib/gnome-session-start; consider dinit user services for what it launches.
5. graninit experiments, one change per clone.

## Log

| Date | Clone | Step | Result |
|---|---|---|---|
| 2026-12-22 | base | package check | GNOME components at 51 in Artix repos |
| 2026-12-22 | test | four GNOME packages | login loops: init-worker missing |
| 2026-12-22 | test | add gnome-session-sysvinit | GNOME Wayland session runs |

## Known issue: settings daemons get the wrong DISPLAY

`gnome-session-start` takes the first socket in /tmp/.X11-unix. Here X0 belongs to root while the
session's Xwayland is :1, so gsd-* received DISPLAY=:0. Present upstream at fulalas/gnome-session-sysvinit 7fe58b7.

Local fix (a package update overwrites it), then log out and back in:

    sudo sed -i.orig 's|\[ -S "\$_f" \] && export DISPLAY=|[ -S "$_f" ] \&\& [ -O "$_f" ] \&\& export DISPLAY=|' /usr/lib/gnome-session-start

Status: verified on the VM 2026-12-22: gsd-media-keys and terminal both report DISPLAY=:1.

## Known issue: Unlock does nothing in Settings > Users

Settings launched from the desktop ran in cgroup /user-1000.userspawn (outside the login session, /1).
Restarted from a terminal inside the session, Unlock worked. `pkexec` also works from the terminal.

Fix being tried (per user):

    mkdir -p ~/.local/share/applications
    sed 's/^DBusActivatable=true/DBusActivatable=false/' /usr/share/applications/org.gnome.Settings.desktop \
      > ~/.local/share/applications/org.gnome.Settings.desktop

Status: fixed and verified on the VM 2026-12-22 (Settings runs in cgroup /1, Unlock works). Other D-Bus-activated apps may be affected.

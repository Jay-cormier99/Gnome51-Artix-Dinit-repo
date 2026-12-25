# GNOME 51 on Artix (dinit)

Updated 2026-12-25. Working in a VM and bare metal (ThinkPad T14 Gen2): GDM at boot, GNOME Wayland login, lock and unlock logout and login.
On bare metal, (Thinkpad T14 Gen2) bluetooth and wifi work.

Start: Artix dinit + KDE Plasma with SDDM, fully updated. Clone the VM, then `sh setup.sh` and reboot.
Replayed on a fresh clone on 2026-12-25: setup.sh ran cleanly and the reboot came up in GDM.

Also now working on Base.
Start: Artix dinit base, fully updated. Clone the VM, then `sh setup.sh` and reboot.

Audio need firmware and audio stack installed.
https://github.com/Jay-cormier99/Artix-Dinit-Audio

Replayed on a fresh clone on 2026-12-25: setup.sh ran cleanly and the reboot came up in GDM.



## Install

On a fresh Artix dinit + KDE Plasma (SDDM) install, as your normal user:

    sudo pacman -S --needed git
    git clone https://github.com/Jay-cormier99/Gnome51-Artix-Dinit-repo
    cd Gnome51-Artix-Dinit-repo
    sh setup.sh
    sudo reboot

## Install GNOME apps

The apps scripts are included in this repo. From the repo directory, after `setup.sh`, install the default GNOME apps:

    cd Gnome51-Artix-Dinit-repo
    sh apps-default.sh

Or install the full GNOME app set (excluding `gnome-calendar` because of a current Artix `geocode-glib` conflict):

    cd Gnome51-Artix-Dinit-repo
    sh apps-full.sh


## What needed fixing

| Symptom | Cause | Fix |
|---|---|---|
| Login loops to SDDM | gnome-session-init-worker missing | gnome-session-sysvinit (galaxy) |
| Daemons get DISPLAY=:0 | start script takes root's X socket | require a socket the user owns |
| Settings > Users will not unlock | Settings D-Bus-activated outside the session | DBusActivatable=false override (also applied to Files) |
| No screen lock under SDDM | GNOME Shell locks only with GDM | use GDM |
| Settings > Apps: "Unable to List Apps" | optional dependency not installed | malcontent |
| Dark mode and accent colours do nothing | ~/.config/gtk-4.0/gtk.css from the Plasma setup | rename it to gtk.css.kde |
| gdm conflicts with the helper | packaging | repackage without the conflict |
| GDM: greeter "not preallocated" | GDM has no userdb | create gdm-greeter accounts |

## Known limitation

With Plasma still installed, "show in folder" requests (for example from Firefox) open Dolphin, started by
D-Bus outside the login session.

After logging into Plasma again, check whether gtk.css has come back.

## Maintenance

A newer gnome-session-sysvinit from the repos would bring back the gdm conflict. Check before
accepting an upgrade, then rerun setup.sh.

## GNOME 51 hides Log Out on single-user, single-session (base) installs
    gsettings set org.gnome.shell always-show-log-out true

## Verified

Login, logout, restart, lock/unlock, user unlock, Files, screen sharing.
Create, switch to and delete a second user. Full replay from this repo on a fresh clone passed.
VM limits: no Wi-Fi or Bluetooth hardware, camera fails, pointer speed has no effect (virtual tablet).
Also verified: shutdown, and suspend/resume (s2idle), which returns to the lock screen.
In a virt-manager VM, wake it with the Send Key menu. A power-key event suspends it again.

## Back to SDDM (from a TTY)

Note: on the Plasma overlay you can just pick Plasma from the GDM session
menu at the login screen — this only applies if you want SDDM specifically.
Not applicable to base installs (no Plasma or SDDM).

    sudo dinitctl --offline disable gdm
    sudo pacman -S sddm-dinit
    sudo dinitctl --offline enable sddm
    sudo reboot
    
## Next

Full feature checks on the replayed clone, then dinit user services for what gnome-session-start launches.

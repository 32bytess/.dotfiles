# system/

Files that cannot live in `$HOME` and are therefore **not** stowed. Install them
by hand; `install.sh` skips this directory.

```sh
sudo install -Dm755 system/bin/hyprland-session /usr/local/bin/hyprland-session
sudo install -Dm644 system/wayland-sessions/hyprland.desktop \
    /usr/local/share/wayland-sessions/hyprland.desktop
```

Removing both files is a complete uninstall — SDDM falls straight back to the
packaged session entry.

## What this fixes: black panel at login

A black internal panel after logging into Hyprland from a cold boot, which
"goes away" if an external monitor is plugged in.

SDDM opens the user session *before* logind removes the greeter session: on this
machine the greeter is torn down roughly 0.8s too late, on every boot. Hyprland
reaches its DRM setup inside that window about half the time, and aquamarine's
`take_device` on the GPU the greeter still holds fails:

```
[libseat] Could not take device: Device or resource busy
libseat: Couldn't open device at /dev/dri/card1
drm: Skipping device .../card1, not a KMS device
drm: Found 1 GPUs
```

Hyprland then comes up on whichever GPU it *could* open. On a hybrid laptop that
is the discrete card, whose only connector is the external one — so the session
is alive and healthy, painting to a display that isn't plugged in, while the
built-in panel stays black. Connecting an external monitor appears to fix it
only because it gives that GPU somewhere to draw; nothing about the monitor
config was ever wrong, and Hyprland never even saw the GPU driving the panel.

`bin/hyprland-session` closes the window by waiting for the greeter session to
disappear from logind before exec'ing `/usr/bin/start-hyprland`.

## Files

| File | Installed to | Notes |
|------|--------------|-------|
| `bin/hyprland-session` | `/usr/local/bin/` | Wrapper; must be outside `$HOME` because the `.desktop` `Exec` cannot expand `$HOME` (see below) |
| `wayland-sessions/hyprland.desktop` | `/usr/local/share/wayland-sessions/` | Shadows the packaged entry; `SessionDir` searches `/usr/local` first |
| `sysctl.d/99-zram-swap.conf` | `/etc/sysctl.d/` | zram swap tuning; overrides tuned's swappiness |
| `modprobe.d/btusb.conf` | `/etc/modprobe.d/` | Disables Bluetooth USB autosuspend |
| `logind.conf.d/10-power-key.conf` | `/etc/systemd/logind.conf.d/` | Stops logind powering off on the power key |

The `Exec=` line has to be one whitespace-free token. SDDM passes it to
`/etc/sddm/wayland-session`, which ends in an unquoted `exec $@`: any quoting is
destroyed by word splitting and never re-interpreted, so an
`Exec=/bin/sh -c '…$HOME…'` form silently breaks the login instead of fixing it.

## What this fixes: freeze when RAM fills up

```sh
sudo install -Dm644 system/sysctl.d/99-zram-swap.conf /etc/sysctl.d/99-zram-swap.conf
sudo sysctl --system
sudo systemctl enable --now systemd-oomd.socket systemd-oomd.service
```

Uninstall: remove `/etc/sysctl.d/99-zram-swap.conf` and
`sudo systemctl disable --now systemd-oomd.socket systemd-oomd.service`.

At 100% RAM the desktop locked up hard and needed a power-button reboot, with
no OOM kill in the journal. Two things combined:

- **`systemd-oomd` was disabled** (preset is enabled, the unit was not), so the
  only killer left was the kernel's, which fires only after minutes of
  thrashing. Fedora's `systemd-oomd-defaults` already puts `ManagedOOMSwap=kill`
  on the root slice and memory-pressure killing on `user@.service`; enabling
  the daemon is all it takes to have the worst offending scope killed within
  seconds.
- **`vm.swappiness=10` on zram swap**, set by tuned's `throughput-performance`
  profile. The only swap is `/dev/zram0`, i.e. compressed RAM. A low swappiness
  makes the kernel evict file-backed pages (running programs' code) instead of
  swapping anonymous memory into zram, so everything re-faults from disk in a
  loop. `sysctl.d/99-zram-swap.conf` sets the zram-appropriate 180; tuned
  reapplies `/etc/sysctl.d` after its profile, so the profile can stay.

Check: `sysctl vm.swappiness` prints 180 (also after `systemctl restart tuned`),
and `oomctl` lists the monitored cgroups.

## What this fixes: Bluetooth earbuds dropping and reconnecting

```sh
sudo install -Dm644 system/modprobe.d/btusb.conf /etc/modprobe.d/btusb.conf
echo on | sudo tee /sys/bus/usb/devices/3-3/power/control  # apply now, no reboot
```

Uninstall: remove `/etc/modprobe.d/btusb.conf` and reboot.

Earbuds disconnected and came back about 15s later, over and over. The earbuds
were fine: the laptop's MediaTek MT7922 Bluetooth firmware (USB `0489:e0e4`,
same card as the `mt7921e` Wi-Fi) crashed, and the kernel reset the device:

```
Bluetooth: hci0: Mediatek coredump end
usb 3-3: reset high-speed USB device number 2 using xhci_hcd
Bluetooth: hci1: HW/SW Version: 0x008a008a, ...
```

The adapter comes back under a new name (hci0, then hci1, then hci2), so
bluetoothd and PipeWire tear down every connection. USB autosuspend is the
usual trigger for these hangs, and `modprobe.d/btusb.conf` turns it off.

If it still happens: put Wi-Fi on 5 GHz, since it shares the radio with
Bluetooth, and try another `linux-firmware` build.

Check: `cat /sys/module/btusb/parameters/enable_autosuspend` prints `N` after a
reboot, and `journalctl -k -b | grep -c 'Mediatek coredump'` stays at 0.

## What this fixes: power key shuts down immediately

```sh
sudo install -Dm644 system/logind.conf.d/10-power-key.conf \
    /etc/systemd/logind.conf.d/10-power-key.conf
sudo systemctl kill -s HUP systemd-logind  # reload; never restart logind, it ends the session
```

Uninstall: remove `/etc/systemd/logind.conf.d/10-power-key.conf` and send the
HUP again.

Both compositors bind `XF86PowerOff` (Hyprland: the rofi power menu, Sway: a
swaynag confirm), but neither takes logind's `handle-power-key` inhibitor, so
logind also acts on the key, and its default is `HandlePowerKey=poweroff`: the
machine shut down before the menu could be used. The drop-in makes logind
ignore a short press. Holding the button still forces the hardware off.

Check: `busctl get-property org.freedesktop.login1 /org/freedesktop/login1
org.freedesktop.login1.Manager HandlePowerKey` prints `s "ignore"`, and a press
opens the power menu while the PC stays on.

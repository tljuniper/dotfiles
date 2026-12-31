# dotfiles

Install system settings:

```bash
nixos-rebuild switch --sudo --flake .#<hostname>
```

For pascal:

```bash
nixos-rebuild switch --sudo --flake .#pascal --target-host pascal
```

Update:

```bash
nix flake update
nixos-rebuild switch --sudo --flake .#<hostname>
```

## Swift desktop install with disko and nixos-anywhere

First off, check that the configuration you want to apply has some way to access
your machine once the installation is done (e.g. ssh daemon turned on and key
configured, or initial password).

In theory, nixos-anywhere is pretty much a one-click install. In practice, the
swift notebook still refuses to boot any NixOS stick in UEFI mode which makes
things more difficult.

### Workaround for booting into nixos installer

On target machine swift:

- Change BIOS setting to allow Legacy and UEFI boot mode
- Boot Ubuntu Live stick
- Change to tty3 with CTRL+ALT+F3 to avoid Ubuntu GUI

```sh
# Install and enable openssh daemon
sudo apt install openssh-server
sudo systemctl start ssh
# Note ip address of this machine
ip addr
# Set password for user "ubuntu"
passwd
```

On source machine:

```sh
nix run github:nix-community/nixos-anywhere -- --flake '.#swift' ubuntu@<ip>
```

This will run kexec and then the target machine will boot into nixos.

### The actual install

On the installer at the target machine, login as user nixos and then:

```sh
# Create the password file for disk encryption
# -n is important so that echo does not create a newline
echo -n "password" > /tmp/secret.key
# Note down new ip address
ip addr
# Change root password
sudo su
passwd
```

On source machine:

```sh
nix run github:nix-community/nixos-anywhere -- --flake '.#swift' root@<other-ip>
```

This won't run kexec again because we're already in a nixos installer on the
target. It should then run disk formatting, install nixos and then reboot the
machine.

On swift, change BIOS settings back to UEFI only after the install.

### Manual steps after new desktop install

- Set up custom keyboard shortcuts
  - Some shortcuts are handled by dconf and are applied via home-manager
  - Shortcuts in the "custom" section need to be filled manually:
    - Terminator
    - Firefox
    - Thunderbird
- Set desktop background
- Set up KeePassXC (including browser extension settings)
- Install browser bookmarks
  - Chrome: automatic restore from file in `.config/chromium/Default/Bookmarks` or restore from `bookmarks.html`
  - Firefox: restore from `bookmarks.json`
- Install browser extensions
  - Privacy Badger
  - vim something
  - KeepassXC
- Link signal-desktop
- Enable tailscale (`sudo tailscale up`)
- Set up nextcloud sync client

## Manual steps for a new Raspberry install

Building an SD card image for Raspberry:

```bash
nix build --flake .#nixosConfigurations.rust.config.system.build.sdImage
```

Flash the image to SD card or USB disk, then boot. SSH access should work out of
the box.

- Tailscale: `sudo tailscale up`
- Home assistant: Install backup to `~/home-assistant` by extracting the
`backup.tar` file into the directory
- Nextcloud:
  - Restore postgres database backup (see below)
  - Restore `nextcloud` folder
  - Restore nginx certs and password files
  - Maybe: reinstall "External Storage" App via GUI and enable link to local scanner folder
- Adguard home:
  - Set up login (instructions in `adguard.nix`)
- Bambuddy:
  - Restore the backup to `/var/lib/bambuddy` (owned by `bambuddy`), or set up
  from scratch (instructions in `bambuddy.nix`)
- Grafana:
  - For a new install admin password is `admin`.
- ha-relay: Set up access token (copy file)
- nomnombring-backend: Create config file and recipes file

## Backups

### Swift

Can be started via the systemd user service.

```sh
sudo systemctl start backup.mount
systemctl --user start backup-swift.service
```

### Dconf settings (manual)

Gnome settings are not backed up automatically. The file
`home-manager/dconf-settings.nix` manages the most important settings via nix.
It can be updated as follows:

```bash
# 1. Backup the existing settings
dconf dump / > dconf-settings.ini
# 2. Edit and manually remove everything that should not be transferred (e.g. window positions etc.)
vim dconf-settings.ini
# 3. Convert to nix
nix-shell -p dconf2nix --command "dconf2nix -i dconf-settings.ini -o dconf-settings.nix"
(If dconf2nix fails for some settings, just delete or modify them)
# 4. Compare and overwrite home-manager/dconf-settings.nix
```

### Raspberry Pis

Backups for Home Assistant and Nextcloud are run nightly.

### Nextcloud Database (manual backup)

The nextcloud database dump is needed when restoring an entire install (not just
the files) from backup.

See also [the official docs](https://docs.nextcloud.com/server/latest/admin_manual/maintenance/restore.html).

```bash
# Create backup
sudo -u postgres pg_dump nextcloud -f /tmp/nextcloud-db_`date +"%Y%m%d"`.bak
# Restore from backup
sudo -u postgres psql -d template1 -c "DROP DATABASE \"nextcloud\";"
sudo -u postgres psql -d template1 -c "CREATE DATABASE \"nextcloud\";"
sudo -u postgres psql -d nextcloud -f nextcloud-db_000000.bak
```

## Garbage collection

```
sudo nix-collect-garbage --older-than 30d
```

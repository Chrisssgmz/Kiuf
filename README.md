# kiuf — Keep It Updated Fedora

A safe, modular, fault-tolerant Bash CLI tool to update **Fedora Workstation**. Compatible with **Bash** and **Zsh**.

`kiuf` sequentially updates **DNF** (DNF4/DNF5), **Flatpak**, and **Snap**, automatically detecting which package managers are installed, active, and have packages before running them. An error in one manager never blocks the rest.

## Features

- **Smart Detection:**
  - **DNF:** Runs `dnf upgrade --refresh`, verifies `sudo` once at the start only when needed (checking passwordless/cached `sudo -n true` first for Distrobox/Podman/Toolbox and `NOPASSWD` setups before falling back to `sudo -v`), and checks if a reboot is required (`dnf needs-restarting -r`, compatible with both DNF5 and DNF4).
  - **Flatpak:** Verifies configured remotes and installed apps (`flatpak remotes` / `flatpak list`) and runs without `sudo` to respect both `--user` and `--system` installations.
  - **Snap:** Verifies `snap` is installed, `snapd` is active (`systemctl is-active`), and snap packages exist before running `sudo snap refresh`.
  - **Optional Managers (disabled by default):**
    - **Firmware (`fwupdmgr`, alias `firmware`):** Refreshes LVFS metadata and updates device firmware (`fwupdmgr update --no-reboot-check`), detecting when a reboot is needed.
    - **Containers (`distrobox`, `toolbox`):** Updates each valid Distrobox container individually (`distrobox upgrade <name>`, avoiding `distrobox upgrade --all` parsing issues on images with multiline OCI labels) and every Fedora Toolbox container (`toolbox run --container <name> sudo dnf upgrade --refresh`).
    - **User Managers (`pipx`, `cargo`, `npm`, `rustup`, `brew`):** Enabled individually with `--with <manager>` or all together via `--with all`.
- **Configuration File:** Optional `~/.config/kiuf/config` (`$XDG_CONFIG_HOME/kiuf/config`) to store default options safely without repeating CLI flags (precedence: defaults < config file < environment variables < CLI flags).
- **Preflight Safety Checks & Locking:**
  - **Single-instance lockfile:** Uses `flock` to prevent concurrent `kiuf` update runs.
  - **Disk space check:** Verifies sufficient free space on `/` (default `2048 MB`) and separate `/boot` (default `150 MB`).
  - **Battery check:** Prevents updates on laptops running on battery below `20%` (ignored when plugged in or charging).
  - **Internet stability check:** Performs lightweight connectivity/stability checks before updating (can be bypassed with `--force`).
- **Desktop Notifications & Interactive Reboot:** Optional desktop summary via `notify-send` (`--notify` or `KIUF_NOTIFY=1`) and optional interactive reboot prompt (`--reboot`) when a reboot is required.
- **Fault-Tolerant:** Classifies each manager as `OK`, `SKIPPED`, or `ERROR` (with its exit code) and exits `0` when all available managers succeed.
- **Formatted Logs & Automatic Rotation:** Saves clean, ANSI-free, structured per-run logs (`Header`, `Quick Summary`, per-manager details, and `Footer`) following the XDG specification, automatically rotating old logs.
- **Clean Terminal UX:** Automatic ANSI colors (disabled when `NO_COLOR` is set or output is not a TTY), clean `Ctrl+C` (`INT`/`TERM`) handling, and a final summary table showing status, per-manager & total change counts (`CHANGES`), and total elapsed time.

## Installation

### Option 1: Install Script

```bash
./install.sh
```

### Option 2: Quick Command

```bash
install -Dm755 ./kiuf ~/.local/bin/kiuf
```

If `~/.local/bin` is not in your `PATH`, add this to `~/.bashrc` or `~/.zshrc`:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

## Uninstallation

To remove `kiuf` from your system, delete the installed executable from `~/.local/bin`:

```bash
rm -f ~/.local/bin/kiuf
```

Optionally, remove stored logs:

```bash
rm -rf "${XDG_STATE_HOME:-$HOME/.local/state}/kiuf"
```

If you also want to remove the project directory, you can delete it manually.

## Usage

```bash
kiuf [OPTIONS]
```

| Option | Description |
| --- | --- |
| `-y, --yes` | Non-interactive mode (automatic confirmation) |
| `-c, --clean` | Post-update cleanup (`dnf autoremove`, `dnf clean packages`, and `flatpak uninstall --unused`) |
| `--check` | Read-only mode: check pending updates without installing (no log created) |
| `--only <manager>` | Run only the specified manager(s): `dnf`, `flatpak`, `snap`, `fwupdmgr` (or `firmware`), `distrobox`, `toolbox`, `pipx`, `cargo`, `npm`, `rustup`, `brew`. Repeatable or comma-separated |
| `--skip <manager>` | Skip specific manager(s). Repeatable or comma-separated |
| `--with <manager>` | Enable optional managers (`fwupdmgr`/`firmware`, `distrobox`, `toolbox`, `pipx`, `cargo`, `npm`, `rustup`, `brew`, or `all`). Disabled by default; repeatable or comma-separated |
| `--config <path>` | Load configuration from a custom file path |
| `--no-config` | Ignore the configuration file |
| `--notify` | Send a desktop notification via `notify-send` when finished |
| `--reboot` | Prompt interactively to reboot if a reboot is required (auto-reboots when combined with `-y`) |
| `--force` | Bypass preflight checks (disk space, battery level, and internet stability) |
| `--no-log` | Run normally without creating or saving a log file |
| `--last-log` | Display the most recent log file (via `$PAGER` or `cat`) and exit |
| `-v, --version` | Show version |
| `-h, --help` | Show help and examples |

## Configuration File

You can store default settings in `${XDG_CONFIG_HOME:-$HOME/.config}/kiuf/config` using simple `KEY=VALUE` lines (parsed safely without executing shell code). Precedence is: **defaults < config file < environment variables < CLI flags**.

Example `~/.config/kiuf/config`:

```ini
# Default behavior
CLEAN=true
NOTIFY=true
MAX_LOGS=30

# Managers
SKIP=snap
WITH=fwupdmgr,distrobox

# Preflight thresholds
MIN_DISK_MB=2048
MIN_BOOT_MB=150
MIN_BATTERY=20
```

Supported keys: `YES`/`ASSUME_YES`, `CLEAN`, `NO_LOG`, `NOTIFY`, `REBOOT`, `FORCE`, `SKIP`, `WITH`, `ONLY`, `LOG_DIR`, `MAX_LOGS`, `LOCK_FILE`, `MIN_DISK_MB`, `MIN_BOOT_MB`, `MIN_BATTERY`, `NET_URL`. Use `--no-config` to ignore the file or `--config <path>` to load an alternate one.

## Logging & Rotation

Every update run automatically writes a clean log file named `kiuf_YYYY-MM-DD_HH-MM-SS.log` containing:

1. **Header:** date/time, hostname, kernel version, and CLI flags used.
2. **Quick Summary:** final status (`OK`, `SKIPPED`, `ERROR`) and change count per manager.
3. **Per-Manager Details:** `=== DNF ===`, `=== FLATPAK ===`, and `=== SNAP ===` with ANSI codes and progress-bar noise stripped.
4. **Footer:** total duration, reboot recommendation, and final exit code.

No log file is created when running `--help`, `--version`, `--last-log`, `--check`, or `--no-log`.

### Environment Variables

| Variable | Default | Description |
| --- | --- | --- |
| `KIUF_CONFIG_FILE` | `${XDG_CONFIG_HOME:-$HOME/.config}/kiuf/config` | Path to the optional configuration file |
| `KIUF_LOG_DIR` | `${XDG_STATE_HOME:-$HOME/.local/state}/kiuf/logs` | Directory where log files are stored |
| `KIUF_MAX_LOGS` | `15` | Maximum number of log files retained (older logs are removed automatically) |
| `KIUF_LOCK_FILE` | `${XDG_RUNTIME_DIR:-/tmp}/kiuf.lock` | Lock file used to prevent concurrent update runs |
| `KIUF_MIN_DISK_MB` | `2048` | Minimum free space required on `/` (in MB) |
| `KIUF_MIN_BOOT_MB` | `150` | Minimum free space required on separate `/boot` (in MB) |
| `KIUF_MIN_BATTERY` | `20` | Minimum battery percentage required when unplugged |
| `KIUF_NET_URL` | `https://fedoraproject.org` | URL used for the internet stability check |
| `KIUF_NOTIFY` | `false` | Enables desktop notifications when set to `1` or `true` |
| `NO_COLOR` | *(unset)* | Disables ANSI colors when set to a non-empty value |

## Examples

```bash
# Full interactive update (saves a formatted log automatically)
kiuf

# Automatic update with cleanup (including DNF package cache)
kiuf -y -c

# Update only DNF, or only DNF and Flatpak
kiuf --only dnf
kiuf --only dnf,flatpak

# Update firmware and containers alongside core managers
kiuf --with fwupdmgr,distrobox,toolbox

# Alias "firmware" works anywhere fwupdmgr is accepted
kiuf --only firmware --check

# Update with all optional managers and send a desktop notification
kiuf --with all --notify

# Check pending updates without installing anything
kiuf --check

# Skip Snap
kiuf --skip snap

# Ignore ~/.config/kiuf/config for a single run
kiuf --no-config -y

# Offer interactive reboot if required after updating
kiuf --reboot

# Bypass preflight checks (disk space, battery, and internet stability)
kiuf --force

# Run without saving a log file
kiuf --no-log -y

# View the most recent update log
kiuf --last-log

# Override log directory and retention limit
KIUF_LOG_DIR=/tmp/kiuf-logs KIUF_MAX_LOGS=5 kiuf -y

# Run without ANSI colors
NO_COLOR=1 kiuf --check
```

# kiuf — Keep It Updated Fedora

A safe, modular, fault-tolerant Bash CLI tool to update **Fedora Workstation**. Compatible with **Bash** and **Zsh**.

`kiuf` sequentially updates **DNF** (DNF4/DNF5), **Flatpak**, and **Snap**, automatically detecting which package managers are installed, active, and have packages before running them. An error in one manager never blocks the rest.

## Features

- **Smart Detection:**
  - **DNF:** Runs `dnf upgrade --refresh`, requests `sudo -v` once at the start only when needed, and checks if a reboot is required (`dnf needs-restarting -r`, compatible with both DNF5 and DNF4).
  - **Flatpak:** Verifies configured remotes and installed apps (`flatpak remotes` / `flatpak list`) and runs without `sudo` to respect both `--user` and `--system` installations.
  - **Snap:** Verifies `snap` is installed, `snapd` is active (`systemctl is-active`), and snap packages exist before running `sudo snap refresh`.
- **Fault-Tolerant:** Classifies each manager as `OK`, `SKIPPED`, or `ERROR` (with its exit code) and exits `0` when all available managers succeed.
- **Formatted Logs & Automatic Rotation:** Saves clean, ANSI-free, structured per-run logs (`Header`, `Quick Summary`, per-manager details, and `Footer`) following the XDG specification, automatically rotating old logs.
- **Clean Terminal UX:** Automatic ANSI colors (disabled when `NO_COLOR` is set or output is not a TTY), clean `Ctrl+C` (`INT`/`TERM`) handling, and a final summary table with total elapsed time.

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
| `-c, --clean` | Post-update cleanup (`dnf autoremove` and `flatpak uninstall --unused`) |
| `--check` | Read-only mode: check pending updates without installing (no log created) |
| `--skip <manager>` | Skip specific managers (`dnf`, `flatpak`, `snap`). Repeatable or comma-separated |
| `--no-log` | Run normally without creating or saving a log file |
| `--last-log` | Display the most recent log file (via `$PAGER` or `cat`) and exit |
| `-v, --version` | Show version |
| `-h, --help` | Show help and examples |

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
| `KIUF_LOG_DIR` | `${XDG_STATE_HOME:-$HOME/.local/state}/kiuf/logs` | Directory where log files are stored |
| `KIUF_MAX_LOGS` | `15` | Maximum number of log files retained (older logs are removed automatically) |
| `NO_COLOR` | *(unset)* | Disables ANSI colors when set to a non-empty value |

## Examples

```bash
# Full interactive update (saves a formatted log automatically)
kiuf

# Automatic update with unused package/runtime cleanup
kiuf -y -c

# Check pending updates without installing anything
kiuf --check

# Skip Snap
kiuf --skip snap

# Run without saving a log file
kiuf --no-log -y

# View the most recent update log
kiuf --last-log

# Override log directory and retention limit
KIUF_LOG_DIR=/tmp/kiuf-logs KIUF_MAX_LOGS=5 kiuf -y

# Run without ANSI colors
NO_COLOR=1 kiuf --check
```

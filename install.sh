#!/usr/bin/env bash
# Installs kiuf (Keep It Updated Fedora) into ~/.local/bin/kiuf without relying on shell aliases.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_FILE="${SCRIPT_DIR}/kiuf"
TARGET_DIR="${HOME}/.local/bin"
TARGET_FILE="${TARGET_DIR}/kiuf"

if [[ ! -f "${SOURCE_FILE}" ]]; then
    printf 'Error: %s not found.\n' "${SOURCE_FILE}" >&2
    exit 1
fi

ACTION="installed"
if [[ -e "${TARGET_FILE}" || -L "${TARGET_FILE}" ]]; then
    ACTION="updated"
fi

mkdir -p "${TARGET_DIR}"
install -m 755 "${SOURCE_FILE}" "${TARGET_FILE}"

printf 'Successfully %s: %s\n' "${ACTION}" "${TARGET_FILE}"

case ":${PATH}:" in
    *":${TARGET_DIR}:"*)
        printf 'You can now run "kiuf --help" from Bash or Zsh.\n'
        ;;
    *)
        printf '\nNotice: %s is not in your current PATH.\n' "${TARGET_DIR}"
        printf 'Add this line to ~/.bashrc (Bash) or ~/.zshrc (Zsh):\n'
        printf '  export PATH="$HOME/.local/bin:$PATH"\n'
        ;;
esac

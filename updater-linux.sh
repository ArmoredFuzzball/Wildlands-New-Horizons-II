#!/usr/bin/env bash
# New Horizons II - installer and updater for Linux
# Put this file in the profile folder, open a terminal there and run:
#     bash install-or-update.sh
# Run it again to update. The Windows version is install-or-update.bat; keep the two in step.

# ---- Settings ---------------------------------------------------------------
REPO='https://github.com/ArmoredFuzzball/Wildlands-New-Horizons-II.git'
BRANCH='moonshot2'
# -----------------------------------------------------------------------------

say()  { printf '\n\033[%sm%s\033[0m\n' "${2:-36}" "$1"; }
fail() { say "FAILED: $1" 31; exit 1; }

run_git() {
    "$GIT" -C "$ROOT" -c safe.directory='*' -c core.autocrlf=false "$@" ||
        fail "Git could not finish (git $1). Check your internet connection and free disk space, then run this again."
}

# confirm QUESTION [no]: with "no", just pressing Enter means no.
confirm() {
    local answer hint='[y/n]'
    if [ "${2:-}" = no ]; then hint='[y/N]'; fi
    while true; do
        printf '%s %s: ' "$1" "$hint"
        read -r answer || { echo; return 1; }
        case "$answer" in
            [Yy]|[Yy][Ee][Ss]) return 0 ;;
            [Nn]|[Nn][Oo])     return 1 ;;
            '') if [ "${2:-}" = no ]; then return 1; fi ;;
        esac
    done
}

assert_game_closed() {
    if find /proc/[0-9]*/fd -maxdepth 1 -type l -printf '%l\n' 2>/dev/null | grep -qF -- "$ROOT/mods/"; then
        fail 'Minecraft seems to be running (its mods are in use). Close the game and run this again.'
    fi
}

find_git() {
    GIT=$(command -v git) && return
    fail 'Git is not installed. Install it, then run this again:
    Debian, Ubuntu, Mint:  sudo apt install git
    Fedora:                sudo dnf install git
    Arch, Manjaro:         sudo pacman -S git
    openSUSE:              sudo zypper install git'
}

main() {
    ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P) || exit 1
    local dotgit="$ROOT/.git" options="$ROOT/options.txt"
    local marker="$dotgit/nh-installer" saved="$dotgit/nh-options.txt"
    local update=false keep=false v

    [ "$(id -u)" -ne 0 ] || fail 'Do not run this as root or with sudo. Use your normal user.'

    # Ignore any Git settings the player already has.
    for v in "${!GIT_@}"; do unset "$v"; done
    export GIT_CONFIG_GLOBAL=/dev/null GIT_TERMINAL_PROMPT=0

    say 'New Horizons II - install / update' 32
    echo "Folder: $ROOT"

    if [ -e "$dotgit" ] && [ ! -e "$marker" ]; then
        fail 'This folder is already a Git repository that this script did not create. Nothing was changed.'
    fi
    find_git
    assert_game_closed

    if [ ! -e "$dotgit" ]; then
        printf '\nThe modpack will be installed into this folder. Files with the same names are overwritten.\n'
        if compgen -G "$(printf '%q' "$ROOT")/mods/*.jar" >/dev/null; then
            say 'WARNING: this profile already has mods. They stay and can clash with the pack. An empty profile is safer.' 33
        fi
        confirm 'Is this the right profile folder?' || { say 'Cancelled. Nothing was changed.' 33; exit 0; }
    fi

    if [ ! -e "$dotgit" ]; then
        mkdir -- "$dotgit" && : > "$marker" || fail 'This folder cannot be written to.'
    fi
    run_git init -q
    rm -f -- "$dotgit"/*.lock      # left by a closed terminal
    run_git config core.autocrlf false
    run_git config core.fileMode false

    # An earlier update was closed halfway: put the player's options back first.
    if [ -e "$saved" ]; then mv -f -- "$saved" "$options" || fail 'options.txt could not be put back.'; fi

    if "$GIT" -C "$ROOT" -c safe.directory='*' rev-parse -q --verify HEAD >/dev/null 2>&1; then update=true; fi

    if $update; then say 'Downloading the update...'
    else say 'Downloading the modpack (about 900 MB, this can take a while)...'; fi
    run_git fetch --depth 1 --no-tags --progress "$REPO" "+refs/heads/$BRANCH:refs/nh/latest"

    if $update && [ -e "$options" ]; then
        if ! "$GIT" -C "$ROOT" -c safe.directory='*' -c core.autocrlf=false \
                diff --quiet --ignore-space-at-eol refs/nh/latest -- options.txt; then
            say "Your options.txt (video, sound, keybinds and other game settings) differs from the pack's version." 33
            confirm "Overwrite YOUR options.txt with the pack's version?" no || keep=true
        fi
    fi

    assert_game_closed
    say 'Installing files...'
    if $keep; then cp -p -- "$options" "$saved" || fail 'options.txt could not be backed up. Nothing was changed.'; fi
    # In a subshell, so that options.txt is put back even when Git fails.
    ( run_git reset --hard refs/nh/latest )
    local result=$?
    if $keep; then
        mv -f -- "$saved" "$options" || fail "options.txt could not be put back. It is saved as $saved"
        echo 'Your options.txt was kept.'
    fi
    [ "$result" -eq 0 ] || exit 1
    say 'Done. You can start the game from the Modrinth App.' 32
}

# One line, read completely before it runs: an update replaces this file while it is running.
main "$@"; exit

#!/bin/sh

action=$1
shift

usage() {
    printf 'Usage: ./%s.sh {codex|claude|opencode|gemini|--all}\n' "$action"
}

fail() {
    printf '%s\n' "$*" >&2
    exit 1
}

if [ "$#" -ne 1 ]; then
    usage >&2
    exit 2
fi

case $1 in
    codex|claude|opencode|gemini) ;;
    --all) set -- codex claude opencode gemini ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
esac

case ${HOME:-} in
    /*) ;;
    *) fail 'HOME must be an absolute path.' ;;
esac

shared_checkout="${HOME%/}/.config/agent-guidelines"
shared_instructions="$shared_checkout/AGENTS.md"

# Give every agent a stable guide path even if the checkout lives elsewhere.
register_checkout() {
    checkout=$(CDPATH='' cd -P "$(dirname "$0")/.." && pwd -P) || exit 1
    [ -r "$checkout/AGENTS.md" ] && [ -r "$checkout/guides/rust-documentation.md" ] ||
        fail "Missing guidelines in $checkout"

    if [ -d "$shared_checkout" ] &&
        [ "$(CDPATH='' cd -P "$shared_checkout" && pwd -P)" = "$checkout" ]; then
        return 0
    fi

    if [ -e "$shared_checkout" ] || [ -L "$shared_checkout" ]; then
        fail "Shared path already exists and points elsewhere: $shared_checkout"
    fi

    mkdir -p "${shared_checkout%/*}" || exit 1
    ln -sn "$checkout" "$shared_checkout" || exit 1
}

instruction_path() {
    case $1 in
        codex) printf '%s/AGENTS.md\n' "${CODEX_HOME:-"$HOME/.codex"}" ;;
        claude) printf '%s/CLAUDE.md\n' "${CLAUDE_CONFIG_DIR:-"$HOME/.claude"}" ;;
        opencode) printf '%s/opencode/AGENTS.md\n' "${XDG_CONFIG_HOME:-"$HOME/.config"}" ;;
        gemini) printf '%s/.gemini/GEMINI.md\n' "${GEMINI_CLI_HOME:-"$HOME"}" ;;
    esac
}

# Check the stored target so uninstall can also remove dangling links.
is_shared_link() {
    [ -L "$1" ] && [ "$(readlink "$1")" = "$shared_instructions" ]
}

install_link() {
    if is_shared_link "$1"; then
        printf 'Already linked %s\n' "$1"
    elif [ -e "$1" ] || [ -L "$1" ]; then
        printf 'Keeping existing %s\n' "$1" >&2
        return 1
    else
        mkdir -p "${1%/*}" && ln -sn "$shared_instructions" "$1" || return 1
        printf 'Linked %s\n' "$1"
    fi
}

uninstall_link() {
    if is_shared_link "$1"; then
        unlink "$1" || return 1
        printf 'Removed link %s\n' "$1"
    elif [ -e "$1" ] || [ -L "$1" ]; then
        printf 'Keeping existing %s\n' "$1"
    else
        printf 'No link at %s\n' "$1"
    fi
}

if [ "$action" = install ]; then
    register_checkout
fi

status=0
for agent do
    destination=$(instruction_path "$agent")
    case $destination in
        /*) ;;
        *)
            printf 'Instruction path for %s must be absolute: %s\n' "$agent" "$destination" >&2
            status=1
            continue
            ;;
    esac
    case $action in
        install) install_link "$destination" || status=1 ;;
        uninstall) uninstall_link "$destination" || status=1 ;;
    esac
done
exit "$status"

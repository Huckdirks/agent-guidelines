#!/bin/sh

action=$1
shift

usage() {
    case $action in
        install) printf 'Usage: ./install.sh [--repair] {codex|claude|opencode|gemini|--all}\n' ;;
        uninstall) printf 'Usage: ./uninstall.sh {codex|claude|opencode|gemini|--all}\n' ;;
    esac
}

fail() {
    printf '%s\n' "$*" >&2
    exit 1
}

repair=false
if [ "$action" = install ] && [ "${1:-}" = --repair ]; then
    repair=true
    shift
fi

if [ "$#" -ne 1 ]; then
    usage >&2
    exit 2
fi

selection=$1
case $selection in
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
    if [ ! -r "$checkout/AGENTS.md" ] || [ ! -r "$checkout/guides/rust/rust-documentation.md" ]; then
        fail "Missing guidelines in $checkout"
    fi

    if [ -d "$shared_checkout" ] &&
        [ "$(CDPATH='' cd -P "$shared_checkout" && pwd -P)" = "$checkout" ]; then
        return 0
    fi

    if [ -e "$shared_checkout" ]; then
        fail "Keeping existing shared path: $shared_checkout"
    fi

    if [ -L "$shared_checkout" ]; then
        if [ "$repair" = false ]; then
            printf 'Dangling shared link: %s\n' "$shared_checkout" >&2
            fail "Run ./install.sh --repair $selection from the current checkout."
        fi

        # Existing agent links use this path and resolve again after it is recreated.
        unlink "$shared_checkout" || exit 1
        ln -sn "$checkout" "$shared_checkout" || exit 1
        printf 'Repaired shared link %s\n' "$shared_checkout"
        return 0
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

# Report a global Codex override that can take precedence over the installed file.
warn_codex_override() {
    override_file="${1%/*}/AGENTS.override.md"
    if [ -f "$override_file" ] && [ -s "$override_file" ]; then
        printf 'Warning: %s may prevent the shared instructions from loading.\n' "$override_file" >&2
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
        install)
            if install_link "$destination"; then
                if [ "$agent" = codex ]; then
                    warn_codex_override "$destination"
                fi
            else
                status=1
            fi
            ;;
        uninstall) uninstall_link "$destination" || status=1 ;;
    esac
done
exit "$status"

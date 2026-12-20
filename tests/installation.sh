#!/bin/sh
set -eu

project=$(CDPATH='' cd -P "$(dirname "$0")/.." && pwd -P)
test_dir=$(mktemp -d "${TMPDIR:-/tmp}/agent-guidelines-install.XXXXXX")
trap 'rm -rf "$test_dir"' EXIT

fail() {
    printf '%s\n' "$*" >&2
    exit 1
}

# Start each group with a fresh home and a checkout that the test can move.
new_fixture() {
    test_home="$test_dir/$1 home"
    checkout="$test_dir/$1 checkout"
    shared="$test_home/.config/agent-guidelines"
    mkdir -p "$test_home" "$checkout"
    cp "$project/AGENTS.md" "$project/install.sh" "$project/uninstall.sh" "$checkout/"
    cp -R "$project/guides" "$project/scripts" "$checkout/"
}

# Capture exit status and diagnostics without changing the caller's environment.
expect_status() {
    expected=$1
    shift
    actual=0
    (
        unset CODEX_HOME CLAUDE_CONFIG_DIR XDG_CONFIG_HOME GEMINI_CLI_HOME
        cd "$test_dir"
        env HOME="$test_home" "$@"
    ) >"$test_dir/stdout" 2>"$test_dir/stderr" || actual=$?
    if [ "$actual" -ne "$expected" ]; then
        cat "$test_dir/stdout" "$test_dir/stderr" >&2
        fail "Expected status $expected, got $actual from $*"
    fi
}

expect_link() {
    if [ ! -L "$1" ] || [ "$(readlink "$1")" != "$shared/AGENTS.md" ] ||
        ! cmp -s "$1" "$checkout/AGENTS.md"; then
        fail "Expected a readable managed link at $1"
    fi
}

expect_absent() {
    if [ -e "$1" ] || [ -L "$1" ]; then
        fail "Expected no file or symlink at $1"
    fi
}

new_fixture default
codex="$test_home/.codex/AGENTS.md"
claude="$test_home/.claude/CLAUDE.md"
opencode="$test_home/.config/opencode/AGENTS.md"
gemini="$test_home/.gemini/GEMINI.md"

expect_status 2 "$checkout/install.sh" --repair
expect_status 2 "$checkout/uninstall.sh" --repair --all
expect_status 0 "$checkout/install.sh" codex
expect_link "$codex"
for instruction in "$claude" "$opencode" "$gemini"; do
    expect_absent "$instruction"
done
cmp "$checkout/guides/rust/rust-documentation.md" "$shared/guides/rust/rust-documentation.md"
expect_status 0 "$checkout/install.sh" --all
for instruction in "$codex" "$claude" "$opencode" "$gemini"; do
    expect_link "$instruction"
done
expect_status 0 "$checkout/install.sh" --all
[ "$(grep -c '^Already linked ' "$test_dir/stdout")" -eq 4 ]
expect_status 0 "$checkout/uninstall.sh" --all
expect_status 0 "$checkout/uninstall.sh" --all
for instruction in "$codex" "$claude" "$opencode" "$gemini"; do
    expect_absent "$instruction"
done
if [ ! -L "$shared" ] || [ ! -r "$shared/AGENTS.md" ]; then
    fail "Uninstallation should preserve the shared checkout"
fi

new_fixture conflicts
codex="$test_home/.codex/AGENTS.md"
claude="$test_home/.claude/CLAUDE.md"
opencode="$test_home/.config/opencode/AGENTS.md"
gemini="$test_home/.gemini/GEMINI.md"
mkdir -p "${codex%/*}" "${claude%/*}" "$opencode"
printf 'Keep my instructions\n' >"$codex"
ln -s "$test_home/missing" "$claude"
expect_status 1 "$checkout/install.sh" --all
expect_link "$gemini"
for instruction in "$codex" "$claude" "$opencode"; do
    grep -Fx "Keeping existing $instruction" "$test_dir/stderr"
done
expect_status 0 "$checkout/uninstall.sh" --all
[ "$(cat "$codex")" = 'Keep my instructions' ]
[ "$(readlink "$claude")" = "$test_home/missing" ]
if [ ! -d "$opencode" ] || [ -n "$(ls -A "$opencode")" ]; then
    fail "An existing instruction directory was modified"
fi
[ ! -L "$gemini" ]

new_fixture move
codex="$test_home/.codex/AGENTS.md"
gemini="$test_home/.gemini/GEMINI.md"
expect_status 0 "$checkout/install.sh" --all
previous_target=$(readlink "$shared")
moved_checkout="$test_dir/moved checkout"
mv "$checkout" "$moved_checkout"
checkout=$moved_checkout
expect_status 1 "$checkout/install.sh" --all
grep -F './install.sh --repair --all' "$test_dir/stderr"
[ "$(readlink "$shared")" = "$previous_target" ]
expect_status 0 "$checkout/install.sh" --repair codex
grep -F "Repaired shared link $shared" "$test_dir/stdout"
expect_link "$codex"
expect_link "$gemini"
expect_status 0 "$checkout/install.sh" --repair codex
grep -F "Already linked $codex" "$test_dir/stdout"

new_fixture shared-conflicts
mkdir -p "${shared%/*}"
ln -s "$moved_checkout" "$shared"
expect_status 1 "$checkout/install.sh" --repair codex
[ "$(readlink "$shared")" = "$moved_checkout" ]
unlink "$shared"
mkdir "$shared"
expect_status 1 "$checkout/install.sh" --repair codex
if [ ! -d "$shared" ] || [ -L "$shared" ]; then
    fail "An existing directory was replaced"
fi
rmdir "$shared"
printf 'Keep my file\n' >"$shared"
expect_status 1 "$checkout/install.sh" --repair codex
[ "$(cat "$shared")" = 'Keep my file' ]
[ ! -d "$test_home/.codex" ]

new_fixture custom
mkdir -p "${shared%/*}"
mv "$checkout" "$shared"
checkout=$shared
custom_codex="$test_home/custom codex"
custom_claude="$test_home/custom claude"
custom_xdg="$test_home/custom xdg"
custom_gemini="$test_home/custom gemini"
mkdir "$custom_codex"
override="$custom_codex/AGENTS.override.md"
printf 'Keep my override\n' >"$override"

with_custom_paths() {
    code=$1
    shift
    expect_status "$code" env CODEX_HOME="$custom_codex" CLAUDE_CONFIG_DIR="$custom_claude" \
        XDG_CONFIG_HOME="$custom_xdg" GEMINI_CLI_HOME="$custom_gemini" "$@"
}

with_custom_paths 0 "$checkout/install.sh" --all
grep -F "Warning: $override may prevent the shared instructions from loading." "$test_dir/stderr"
expect_link "$custom_codex/AGENTS.md"
expect_link "$custom_claude/CLAUDE.md"
expect_link "$custom_xdg/opencode/AGENTS.md"
expect_link "$custom_gemini/.gemini/GEMINI.md"
[ ! -L "$shared" ]
with_custom_paths 0 "$checkout/install.sh" codex
grep -F "Warning: $override" "$test_dir/stderr"
[ "$(cat "$override")" = 'Keep my override' ]
: >"$override"
with_custom_paths 0 "$checkout/install.sh" codex
[ ! -s "$test_dir/stderr" ]
with_custom_paths 0 "$checkout/uninstall.sh" --all
for instruction in "$custom_codex/AGENTS.md" "$custom_claude/CLAUDE.md" \
    "$custom_xdg/opencode/AGENTS.md" "$custom_gemini/.gemini/GEMINI.md"; do
    expect_absent "$instruction"
done
if [ ! -f "$override" ] || [ ! -f "$shared/AGENTS.md" ]; then
    fail "Uninstallation removed the override or shared instructions"
fi

printf '%s\n' 'Installer tests passed.'

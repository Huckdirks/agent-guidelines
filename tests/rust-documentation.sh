#!/bin/sh
set -eu

project=$(CDPATH='' cd -P "$(dirname "$0")/.." && pwd -P)
test_crate=$(mktemp -d "${TMPDIR:-/tmp}/agent-guidelines-rust.XXXXXX")
trap 'rm -rf "$test_crate"' EXIT

mkdir "$test_crate/src"
# Extract the first Rust block in the worked example and require a closing fence.
awk '
    /^## Worked example$/ { in_section = 1; next }
    in_section && /^## / { exit }
    in_section && !in_block && /^```rust$/ { in_block = 1; next }
    in_block && /^```$/ { complete = 1; exit }
    in_block { print }
    END { if (!complete) exit 1 }
' "$project/guides/rust/rust-documentation.md" >"$test_crate/src/lib.rs" ||
    { printf '%s\n' 'Could not extract the Rust worked example.' >&2; exit 1; }

cat >"$test_crate/Cargo.toml" <<'TOML'
[package]
name = "frame_reader"
version = "0.1.0"
edition = "2021"
TOML

cd "$test_crate"
export CARGO_TARGET_DIR="$test_crate/target"
cargo test --offline --doc
RUSTDOCFLAGS="${RUSTDOCFLAGS:+$RUSTDOCFLAGS }-D warnings" cargo doc --offline --no-deps
test -f "$CARGO_TARGET_DIR/doc/frame_reader/index.html"
test -f "$CARGO_TARGET_DIR/doc/frame_reader/fn.take.html"

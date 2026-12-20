# Agent guidelines

## Rust documentation

Apply these defaults to Rust work.
Follow the user's instructions and more specific project guidance.

Before writing or reviewing Rust documentation, or changing Rust code in a way that affects its documentation, read the Rust documentation guide.
If these instructions are part of a project that includes `guides/rust/rust-documentation.md` alongside them, use that copy.
Otherwise, read `~/.config/agent-guidelines/guides/rust/rust-documentation.md`.
Read it once per task unless it changes.
If it is unavailable, continue with the defaults below and mention the missing reference.
Skip the reference for unrelated work.

- Read the relevant code and tests first.
  Keep documentation in sync with the change.
  Preserve accurate explanations and keep edits within scope.
- Document every new or changed item, including private helpers.
  Give simple helpers one useful sentence.
  Explain important contracts, invariants, tradeoffs, and surprising behavior in more depth.
- Keep the primary guide in rustdoc.
  Use `//!` for crates and modules, `///` for items, and `//` for local reasoning.
  State only verified guarantees.
- Cover every nontrivial public operation with a meaningful, preferably executable example.
  Shared examples are welcome.
  Prefer `?`, use `expect("reason")` for justified assumptions, and reserve `unwrap()` for input whose validity is immediately obvious.
- Document unsafe obligations and justify unsafe operations locally.
  Use the guide's crate lint defaults for new crates and respect existing lint policy.
- Check doctests and rendered documentation for affected targets when possible.
  Report checks that failed or could not run.

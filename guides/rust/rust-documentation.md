# Rust documentation style guide

Write for the caller choosing an API and the maintainer changing it six months later.
Give both readers a short answer first.
Add enough detail to predict the outcome of an edge case, choose an alternative, or preserve an invariant.

## Contents

- [Working rules](#working-rules)
- [Crates and modules](#crates-and-modules)
- [Items and implementation comments](#items-and-implementation-comments)
- [API contracts](#api-contracts)
- [Worked example](#worked-example)
- [Examples and doctests](#examples-and-doctests)
- [Safety](#safety)
- [Performance, concurrency, and determinism](#performance-concurrency-and-determinism)
- [Formatting and navigation](#formatting-and-navigation)
- [Repository documentation](#repository-documentation)
- [Lints and verification](#lints-and-verification)
- [References](#references)

## Working rules

1. Read the applicable project instructions, nearby documentation, signatures, implementations, tests, and relevant feature gates.
   Follow more specific project rules and established terminology.
2. Identify observable behavior and the decisions a reader has to make.
   Verify assumptions against the code and the intended contract.
   If the two disagree, flag the discrepancy and describe only what the evidence supports.
3. Document **every item**, public and private, in the work being added or changed.
   Keep simple items brief.
   For a documentation pass, cover every item in the requested scope.
   For a targeted code change, update affected docs and examples without reformatting unrelated files.
4. Preserve useful rationale.
   Edit the source of generated documentation, such as a template, macro, or generator.
   Avoid hand-editing regenerated output.
5. Check the examples, links, and rendered pages.
   Report what ran, any limitations, and unresolved issues.

Treat examples in this guide as illustrations.
Use the target project's real names, feature flags, error types, and guarantees.
Never infer a design motivation, stability promise, speedup, or safety argument from a name alone.

## Crates and modules

### Crate landing page

Keep the primary learning path in rustdoc, following the approach of [`regex` and `csv`](#ref-regex-csv).
A reader opening the crate page should be able to complete one useful task without leaving it.

Use `//!` at the crate root.
For a substantial library, lead with a sentence about its purpose, then provide the following where relevant.

1. Describe which problem it solves and when to use it.
2. Show the dependency setup, required features, or runtime configuration.
3. Give a complete, small example with an observable result.
4. Introduce the main types in the order a caller encounters them.
5. Explain important guarantees, limitations, feature defaults, and platform requirements.
6. Link to deeper module docs, recipes, and release notes where available.

Put longer workflows in task-oriented rustdoc sections or a tutorial module.
Use headings such as “Reading a partial frame” or “Replaying a run with a seed”.
Keep the API usable offline.
A separate book is optional when a mature project already needs one.
Do not start a book as routine documentation work.

### Modules

Give every module a purpose.
For a substantial module, explain what it owns, what it delegates, and the entry points a reader should try first.
Document invariants that span several items here, then link back to them.

```rust
//! Schedules events for the current turn.
//!
//! The queue orders events by priority. Events with the same priority
//! run in insertion order, which makes ties reproducible.
//!
//! Call [`Queue::push`] to schedule an event and [`Queue::pop`] to remove
//! the next one. The caller executes each event after removal.
```

A small private module may need only a single line.

```rust
//! Converts fixture names into paths relative to the test data directory.
```

## Items and implementation comments

Use `///` immediately above the item it describes.
Use `//!` inside the enclosing crate or module.
Keep the first paragraph to a single sentence that stands on its own in search results and module listings.
Start with a capital letter and end with a period.

| Item                        | Lead with                                                       | Expand when useful                                               |
| --------------------------- | --------------------------------------------------------------- | ---------------------------------------------------------------- |
| Function or method          | A present-tense verb such as “Returns”, “Creates”, or “Removes” | State changes, boundaries, failures, alternatives                |
| Struct or union             | A noun phrase describing what a value represents                | Valid states, ownership, construction, layout obligations        |
| Field                       | Meaning in the domain                                           | Units, ranges, defaults, sentinel values                         |
| Enum and each variant       | What choice or state it models                                  | When it occurs, payload meaning, legal transitions               |
| Trait                       | The capability it provides                                      | Caller guarantees, implementor obligations, method relationships |
| Associated type or constant | Its role in the surrounding abstraction                         | Constraints, relationship to other items                         |
| Type alias                  | Why this name exists                                            | Domain meaning or assumptions callers must preserve              |
| Constant or static          | What the value controls                                         | Units, provenance, initialization, synchronization               |
| Macro                       | What it generates or evaluates                                  | Accepted forms, evaluation count, generated names, restrictions  |
| Re-export                   | Which entry point callers should use                            | Why the item is exposed here and where its main docs live        |

Document private items, including `pub(crate)` items, fields, test helpers, and simple functions.
One short sentence is enough for a straightforward helper.
Use the trait definition for shared behavior and explain implementation-specific behavior at the implementation.
For constructs rustdoc cannot usefully display, put the explanation next to the code with `//`.

### Simple private helper

```rust
/// Returns the number of complete four-byte words in a buffer of `len` bytes.
fn word_count(len: usize) -> usize {
    len / 4
}
```

Avoid wording such as “Helper function that computes the word count”.
The useful detail here is how a partial word is handled.

### Types and fields

```rust
/// A limit on the number of jobs that may run at once.
pub enum WorkerLimit {
    /// Uses the parallelism available when the pool starts.
    Automatic,

    /// Caps the pool at the specified number of workers.
    Fixed(std::num::NonZeroUsize),
}

/// Settings applied when a worker pool starts.
pub struct PoolConfig {
    /// The maximum number of concurrent jobs.
    pub limit: WorkerLimit,

    /// The time to wait for a job before retiring an idle worker.
    ///
    /// A value of zero retires the worker as soon as its queue empties.
    pub idle_timeout: std::time::Duration,
}
```

### Traits

Separate what a caller may rely on from what an implementor must uphold.
Explain required and provided methods, valid call sequences, and any laws the compiler cannot enforce.
Document a default method's behavior and whether overrides may change it.

```rust
/// A source of repeatable simulation draws.
///
/// # Implementing this trait
///
/// Two instances of the same implementation, initialized with the same
/// seed, must yield identical draws for the same sequence of calls.
/// Implementations must preserve this property across worker threads.
pub trait DrawSource {
    /// Advances the sequence and returns the next draw.
    fn next_draw(&mut self) -> u32;
}
```

### Local reasoning

Use `//` to preserve a reason that would otherwise disappear during refactoring.
Prefer a precise sentence about the consequence of changing the code.

```rust
// Equal priorities must preserve submission order. Reordering ties would
// assign the same random draws to different events during replay.
events.sort_by_key(|event| event.priority);
```

Skip narration such as `// Sort the events.`
Keep public promises in rustdoc even when an implementation comment explains how they are upheld.

## API contracts

Start with the most useful observable outcome.
Explain relevant input ranges, units, rounding, order, mutation, ownership, lifetimes, and side effects.
For example, “Returns a byte offset into the original string” answers a question that “Returns the index” leaves open.

Use ordinary paragraphs for parameters and return values.
Reserve dedicated argument or return sections for complex relationships, multiple units, or structured results.
A list repeating argument names and Rust types rarely helps.

### Default section order

After the summary and behavior paragraphs, use the following order when it fits.
Include only applicable sections.
Move safety requirements, pitfalls, or likely failure conditions ahead of the example when that helps readers use it correctly.
Use a project-specific heading such as `# Determinism` when it answers a real question.

| Heading                        | What the reader should learn                                                      |
| ------------------------------ | --------------------------------------------------------------------------------- |
| `# Examples`                   | A useful operation and its expected outcome                                       |
| `# Errors`                     | Which inputs or conditions produce each meaningful failure and what state remains |
| `# Panics`                     | Exactly which reachable conditions panic and how to avoid them                    |
| `# Safety`                     | Obligations necessary for sound use or implementation                             |
| `# Performance`                | Costs that affect an API choice                                                   |
| `# Cancel safety`              | What happens when an in-progress future is dropped                                |
| `# Platform-specific behavior` | Differences across supported targets                                              |
| `# Implementation notes`       | Useful details that may change without breaking the contract                      |
| `# See also`                   | Related operations and when to prefer each                                        |

### Failure behavior

- For `Result`, use `# Errors` and name the conditions that lead to `Err`.
  Link to relevant error types or variants.
  Explain partial writes, consumed input, rollback, and retry behavior when relevant.
  Share common rules at the type or module level and link to them from each affected method.
- For `Option`, say what `None` means in the behavior paragraph.
  Distinguish “temporarily empty” from “permanently exhausted” if both states are possible.
- For iterators and futures, identify when failure surfaces.
  Construction may succeed even if iteration or polling later fails.
- For `# Panics`, state the boundary precisely and link to a checked alternative if one exists.
  Skip speculative panics deep inside arbitrary caller code.
  Keep invalid inputs that cause undefined behavior under `# Safety`.

```rust
/// Returns the participant at zero-based position `index`.
///
/// # Panics
///
/// Panics if `index >= self.len()`. Use [`Self::get`] when the position
/// may be out of bounds.
```

Avoid “Returns an error if the operation fails” and “Panics on invalid input”.
Supply the condition a caller can act on.

## Worked example

The following is the complete `src/lib.rs` of a small illustrative library named `frame_reader`.
The crate page teaches a workflow.
The function page turns the important edge cases into assertions.
The error type links back to the operation that produces it.

```rust
//! Reads fields from an in-memory byte stream.
//!
//! Use [`take`] to borrow each field and advance the unread slice.
//! If a field is incomplete, the unread slice stays intact.
//!
//! # Reading a length-prefixed message
//!
//! ```rust
//! use frame_reader::{take, TooShort};
//!
//! fn main() -> Result<(), TooShort> {
//!     let mut input: &[u8] = b"\x03cat!";
//!     let length = take(&mut input, 1)?[0];
//!     let message = take(&mut input, usize::from(length))?;
//!
//!     assert_eq!(message, b"cat");
//!     assert_eq!(input, b"!");
//!     Ok(())
//! }
//! ```

#![warn(missing_docs)]
#![deny(rustdoc::broken_intra_doc_links)]
#![warn(rustdoc::private_intra_doc_links)]

/// The unread slice contained fewer bytes than [`take`] requested.
#[derive(Debug, PartialEq, Eq)]
pub struct TooShort;

/// Borrows the next `count` bytes and advances `input` past them.
///
/// A count of zero returns an empty slice and leaves `input` unchanged.
/// The returned bytes borrow the original buffer, so callers can keep
/// one field while reading the next.
///
/// # Errors
///
/// Returns [`TooShort`] without advancing `input` if fewer than `count`
/// bytes remain.
///
/// # Examples
///
/// ```rust
/// use frame_reader::{take, TooShort};
///
/// # fn main() -> Result<(), TooShort> {
/// let mut input: &[u8] = b"abc";
/// let first = take(&mut input, 1)?;
/// assert_eq!(take(&mut input, 0)?, b"");
/// assert_eq!(take(&mut input, 3), Err(TooShort));
/// assert_eq!(input, b"bc");
/// assert_eq!(take(&mut input, 2)?, b"bc");
/// assert_eq!(first, b"a");
/// assert!(input.is_empty());
/// # Ok(())
/// # }
/// ```
///
/// # Performance
///
/// Splits the slice in O(1) time without copying or allocating.
pub fn take<'a>(input: &mut &'a [u8], count: usize) -> Result<&'a [u8], TooShort> {
    if count > input.len() {
        return Err(TooShort);
    }

    let (field, rest) = (*input).split_at(count);
    *input = rest;
    Ok(field)
}
```

Keep the first example easy to copy.
The second example is longer because callers need to understand what remains readable after a failed operation.
Do not copy this amount of detail onto a trivial accessor.

## Examples and doctests

Cover every nontrivial public operation with an example.
A single example may cover multiple methods or types.
Link to it from the other items so a reader landing directly on a method can find it.
A simple getter can rely on the parent type's example.

- Use the public path a downstream user would import.
  Keep imports, required features, and essential setup visible.
- Show an outcome with `assert_eq!`, `assert!`, or `matches!`.
  Use printing when the output itself is the lesson.
- Demonstrate a failure or boundary case if it changes how the API should be used.
- Keep examples deterministic, small, and independent of the network, clock, machine, and test order when possible.
- Prefer a complete program for crate onboarding and a focused snippet for an individual method.
  Start hidden setup lines with a hash followed by a space.
  Rustdoc still compiles these lines.
  Never hide a step the reader needs to understand the result.
- For private helpers, test behavior through public examples or local unit tests.
  A rustdoc example compiled as an external caller cannot directly access a private helper.
- Prefer a real example in `examples/` for multi-file workflows or lengthy setup.
  Link to it and retain a small, checked usage example in rustdoc.

### Choosing between `?`, `expect()`, and `unwrap()`

Apply this order to examples.

1. **Propagate with `?`** when the caller must handle an ordinary failure.
   This includes file access, user input, configuration, and network operations.
   Use a visible or hidden `Result`-returning function.
2. **Use `expect("reason")`** when continuing is impossible and a justified assumption makes propagation inappropriate.
   Explain why success is expected.
   If you cannot name that reason, propagate or handle the error.
3. **Allow `unwrap()` only when validity is immediately obvious at the call site.**
   A short, in-range numeric literal is an example.
   A complicated fixed pattern, a file path, or an assumed successful lookup deserves more explanation.
   When in doubt, use `?` or a justified `expect()`.

If failure is what the example teaches, assert on the result directly.

```rust
# fn main() -> Result<(), std::num::ParseIntError> {
let input = String::from("8080");
let port = input.parse::<u16>()?;
assert_eq!(port, 8080);

let fields = ["id", "name"];
let id = fields.first().expect("the fixture starts with an ID column");
assert_eq!(*id, "id");

assert_eq!("42".parse::<u8>().unwrap(), 42);
assert!("256".parse::<u8>().is_err());
# Ok(())
# }
```

The leading hash and space on hidden lines are rustdoc source syntax.
Use plain Rust when writing a standalone example file.

### Choosing a fence

| Fence                                 | Use                                                                                   |
| ------------------------------------- | ------------------------------------------------------------------------------------- |
| `rust` or an unlabelled rustdoc fence | Compile and run the example by default                                                |
| `no_run`                              | Compile a valid example whose execution requires a service, device, or external setup |
| `compile_fail`                        | Demonstrate a compile-time restriction, preferably alongside a valid version          |
| `should_panic`                        | Demonstrate a documented panic with minimal unrelated setup                           |
| `ignore`                              | Last resort when even compilation is impractical. Give the reason                     |
| `text`                                | Display output, pseudocode, or other non-Rust material                                |

A `compile_fail` test can pass for an unrelated compiler error.
Check that the intended restriction causes the failure.
Never silence a broken example by changing its fence.
A compile-only check leaves runtime behavior untested.

## Safety

Document the soundness obligations of every unsafe function and unsafe trait in `# Safety`.
For a function, explain what callers must establish and how long it must remain true.
For a trait, explain what every implementation must uphold and what safe code may assume.
Cover bounds, validity, initialization, alignment, aliasing, lifetimes, thread safety, and ownership as applicable.

Justify each unsafe block and unsafe implementation with an adjacent `// SAFETY:` comment.
Connect the required conditions to concrete checks, types, or established invariants.
For safe APIs, discharge every obligation internally.
Even a caller who violates a documented precondition of a safe function must be protected from undefined behavior.

```rust
/// Returns the first byte of `bytes`.
///
/// # Safety
///
/// The caller must ensure that `bytes` is nonempty. Passing an empty
/// slice causes undefined behavior.
pub unsafe fn first_unchecked(bytes: &[u8]) -> u8 {
    // SAFETY: The caller guarantees a nonempty slice, so index zero
    // is in bounds. The slice already contains initialized bytes.
    unsafe { *bytes.get_unchecked(0) }
}
```

This example illustrates the split between the public obligation and the local proof.
Prefer a safe operation such as `bytes.first()` when it meets the project's needs.
Never add unsafe code solely to demonstrate documentation style.
If the proof is missing, surface the uncertainty instead of inventing a justification.

## Performance, concurrency, and determinism

Give a cost when it affects a choice.
Define variables in complexity bounds and distinguish worst-case, average, and amortized costs.
Mention allocation reuse, copies, caching, blocking, and synchronization when they matter.
Support measured claims with the benchmark and workload.
Keep changeable implementation details separate from stable promises.

Where similar APIs exist, explain when to choose each and link between them.

```rust
/// Returns any matching job.
///
/// Use [`Self::find_first`] when the earliest submission matters.
/// If several jobs match, repeated searches may return different jobs.
```

For async or concurrent code, check the following questions as applicable.

- Does a call block the thread, suspend the task, or return immediately?
- Which resource, capacity limit, or event allows progress?
- Are results ordered by submission, discovery, or completion?
- What happens to buffered items during shutdown?
- If a future is dropped, which data, reservations, or effects remain?
- Does a seed reproduce results across schedules, worker counts, versions, or platforms?
  State the actual scope of reproducibility.

```rust
/// Receives one job result in completion order.
///
/// Waits while the queue is empty and workers are still active.
/// Returns `None` once all workers have exited and the queue is empty.
///
/// # Cancel safety
///
/// Dropping a pending receive leaves queued results available to the
/// next receiver. It does not cancel jobs already running.
```

Check cancellation behavior against the implementation, including intermediate suspension points.
Do not assume a wrapper inherits the cancellation guarantees of an inner operation.

## Formatting and navigation

- Aim for 88 columns in Rust documentation comments, counting indentation and comment markers.
  Keep paths, URLs, and code intact when wrapping would hurt readability.
- In standalone Markdown, start each prose sentence on a new source line.
  Keep a paragraph together with single newlines and separate paragraphs with a blank line.
  Exempt tables, headings, code, and other structured content.
- Use concise sentences, active verbs, and consistent domain terms.
  Avoid filler, promotional adjectives, emoji, and claims that a step is “obvious” or “simple”.
- Separate paragraphs, headings, lists, and examples with blank documentation lines.
  Use `#` for top-level sections within a rustdoc item and `##` for their subsections.
- Enclose Rust identifiers, expressions, parameters, feature names, literals, and keywords in backticks.
  Use ordinary prose for concepts.
- Link the first meaningful reference to a related item in each documentation block.
  Link again where it helps readers choose an alternative or recover from an error.
  Keep plain parameter names such as `index` unlinked.
- Use rustdoc paths for Rust items.
  Avoid fragile links to generated HTML filenames and public links to private internals.
  Check that links are still valid when optional features are disabled.

```rust
/// Creates a [`Queue`] with space for at least `capacity` jobs.
///
/// Use [`Self::new`] when the initial job count is unknown.
///
/// # Errors
///
/// Returns [`QueueError::TooLarge`] if the requested capacity exceeds
/// [`crate::MAX_JOBS`].
```

When names collide, qualify the path or use a rustdoc disambiguator such as ``[`struct@Queue`]`` or ``[`macro@select`]``.
Check the rendered link and visible label.

## Repository documentation

Give each document a clear audience.
Keep the detailed API contract in rustdoc and link to it from other entry points.
Use the project's existing documentation layout.

### README.md

Help a reader decide whether the project fits and reach one working result.

- Open with the purpose, intended user, and current maturity if it affects adoption.
- Show prerequisites and the shortest working installation or build command.
  Include required features, an executable quick start, and an expected outcome.
- For a CLI, show a real invocation, input, and output.
  For a library, show the dependency and one meaningful call.
  For a workspace, give a small crate-to-responsibility table.
- Link to rustdoc, examples, contribution instructions, releases, and licensing where they exist.
  Separate shipped functionality from plans.
  Keep badges minimal.

For example, a CLI quick start might pair `frame-reader inspect samples/one.bin` with the expected line `1 frame, 3 payload bytes`.
Use a real fixture and verify the command before publishing it.
Test standalone README examples separately unless the build actually includes them in rustdoc.

### ARCHITECTURE.md

Write for a contributor who knows Rust and is opening the codebase for the first time.
Begin with the system's inputs, outputs, and design goals.
Describe the major components, allowed dependencies, ownership of mutable state, and one representative operation from start to finish.
Explain where a new behavior belongs, which tests cover it, and which boundaries must remain intact.
Use a diagram only when it clarifies data flow or dependencies.
Avoid exhaustive file trees that duplicate the repository.

A useful invariant names the rule, why it matters, and how to verify it.

> **Deterministic job execution**
>
> The coordinator assigns each job a seed before it enters the worker queue.
> Assigning seeds inside workers would make results depend on scheduling.
> Run the same batch with one worker and four workers and compare results by job ID.

Document a rule like this only when the design supports it.
If it is a future goal, label it as such.

### Other documents

Add or update supporting material when it serves the task.

| Location          | Keep here                                                           |
| ----------------- | ------------------------------------------------------------------- |
| `CONTRIBUTING.md` | Toolchain, setup, tests, generated files, and contribution workflow |
| `CHANGELOG.md`    | User-visible changes grouped by release                             |
| `MIGRATION.md`    | Before-and-after examples and actions required by breaking changes  |
| `examples/`       | Complete runnable workflows                                         |
| `docs/adr/`       | Consequential decisions, their status, alternatives, and tradeoffs  |
| `BENCHMARKS.md`   | Workloads, environment, reproduction commands, and interpretation   |
| `SECURITY.md`     | The project's established reporting process                         |

Avoid generating empty documents or introducing a new documentation system for a small change.

## Lints and verification

### Crate lint defaults

Use these crate-root attributes for new Rust crates unless project policy sets a different baseline.

```rust
#![warn(missing_docs)]
#![deny(rustdoc::broken_intra_doc_links)]
#![warn(rustdoc::private_intra_doc_links)]
```

For existing crates, check crate attributes, Cargo lint tables, workspace inheritance, and CI first.
Adopt these defaults during a lint or documentation setup task where compatible.
Preserve stricter rules and avoid unrelated lint churn.
Do not suppress a warning just to make a check pass.

`missing_docs` covers publicly exported items.
Review private items separately, including simple helpers and fields.
The private-link lint catches public references that readers of the ordinary API pages cannot follow.

### Check the affected targets

Use the repository's documented commands when available.
From a workspace root, the usual library checks are as follows.

```sh
cargo test --workspace --doc
cargo doc --workspace --no-deps
```

Inspect the ordinary public pages before generating private documentation.
For a separate review of internal pages, keep the output in a different target directory.

```sh
cargo doc --workspace --no-deps --document-private-items --target-dir target/doc-private
```

For a focused change, substitute `-p package-name` for `--workspace` with the actual package name.
Use the supported feature combinations, targets, and toolchain.
Do not assume all features can be enabled together.
For binary-only packages, check the binary docs and exercise CLI examples or integration tests separately.
Cargo's ordinary doctest target is the library.

When strict documentation checks are appropriate, preserve any existing flags.

```sh
RUSTDOCFLAGS="${RUSTDOCFLAGS:-} -D warnings" cargo doc --workspace --no-deps
```

### Final review

- Read the crate or module index and one changed item as a user would.
  Check the summary, section order, links, hidden lines, examples, and feature visibility.
- Confirm that examples demonstrate the promised behavior and use the real public API.
  Check external URLs and standalone Markdown examples separately.
- Check private coverage, including short descriptions for simple helpers.
  Look for undocumented invariants and unjustified unsafe operations.
- Compare the documentation against behavior, tests, and supported configurations.
  Recheck linked alternatives, errors, partial effects, and cancellation after behavior changes.
- Report which checks passed, failed, or could not run.
  Distinguish a successful documentation build from a passing doctest suite and a visual review.

## References

Use these sources for deeper questions.
The style choices in this guide are local defaults.

- [Rust API Guidelines on documentation](https://rust-lang.github.io/api-guidelines/documentation.html) covers public contracts and example coverage.
- [The rustdoc book](https://doc.rust-lang.org/rustdoc/how-to-write-documentation.html) covers summaries and documentation structure.
- [Intra-doc links](https://doc.rust-lang.org/rustdoc/write-documentation/linking-to-items-by-name.html), [doctests](https://doc.rust-lang.org/rustdoc/write-documentation/documentation-tests.html), and [lints](https://doc.rust-lang.org/rustdoc/lints.html) describe tooling behavior.
- [Rust standard library safety comments](https://std-dev-guide.rust-lang.org/policy/safety-comments.html) explains how safety obligations and local justifications interact.
- [`Vec`](https://doc.rust-lang.org/std/vec/struct.Vec.html#guarantees) distinguishes guarantees from changeable implementation details.
- <a name="ref-regex-csv" id="ref-regex-csv"></a>[`regex`](https://docs.rs/regex/latest/regex/) and [`csv`](https://docs.rs/csv/latest/csv/tutorial/) teach workflows inside rustdoc. <!-- markdownlint-disable-line MD033 -->
- [Tokio's receiver](https://docs.rs/tokio/latest/tokio/sync/mpsc/struct.Receiver.html#method.recv) and [Rayon's parallel iterators](https://docs.rs/rayon/latest/rayon/iter/trait.ParallelIterator.html#method.find_any) illustrate cancellation and ordering.
- [Serde's serializer](https://docs.rs/serde/latest/serde/trait.Serializer.html) explains implementor responsibilities.
- [`anyhow` source](https://docs.rs/anyhow/latest/src/anyhow/lib.rs.html) shows how hidden setup can focus an example.
- [rust-analyzer architecture](https://rust-analyzer.github.io/book/contributing/architecture.html) demonstrates boundaries and architectural invariants.

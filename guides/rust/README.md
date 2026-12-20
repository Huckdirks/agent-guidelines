# Rust

[All sections](../../README.md#sections)

## Available guides

| Guide | When to use it |
| --- | --- |
| [Rust documentation](rust-documentation.md) | Write or review rustdoc, explain API contracts and safety requirements, and check examples with Cargo. |

## Documentation in practice

What happens when a caller requests three bytes and only two remain?
In the [worked example](rust-documentation.md#worked-example), `take` returns `TooShort` and leaves both bytes available for the next read.
The doctest checks the error and then reads those same two bytes successfully.

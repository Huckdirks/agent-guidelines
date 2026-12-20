# Agent Guidelines

[![CI](https://github.com/Huckdirks/agent-guidelines/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Huckdirks/agent-guidelines/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/Huckdirks/agent-guidelines)](https://github.com/Huckdirks/agent-guidelines/releases/latest)
[![License](https://img.shields.io/github/license/Huckdirks/agent-guidelines)](LICENSE)

Agent Guidelines gives developers and teams a shared set of instructions for
coding agents.
The first guide covers writing and reviewing Rust documentation, from crate
landing pages to API contracts, safety requirements, and doctests.
Use it as a reference yourself or give your agents the same defaults through
[`AGENTS.md`](AGENTS.md).

## Quick start

You need Git to clone the repository and a POSIX shell with symlink support to
run the installer on macOS or Linux.
From your existing checkout, start at `./install.sh codex`.

```sh
git clone https://github.com/Huckdirks/agent-guidelines.git
cd agent-guidelines
./install.sh codex
```

The installer prints `Linked` followed by the path to the agent's instructions.
For Codex with the default configuration, verify that the link resolves to the
shared instructions from the checkout.

```sh
cmp AGENTS.md "$HOME/.codex/AGENTS.md" &&
    printf '%s\n' 'Codex instructions match the checkout.'
```

Start a new session to use the instructions.
The installer makes your checkout available at `~/.config/agent-guidelines`,
creating a symlink if the checkout lives elsewhere.

## Choose an agent

| Agent | Install command | Default global instruction file |
| --- | --- | --- |
| [Codex](https://developers.openai.com/codex/guides/agents-md) | `./install.sh codex` | `~/.codex/AGENTS.md` |
| [Claude Code](https://code.claude.com/docs/en/memory) | `./install.sh claude` | `~/.claude/CLAUDE.md` |
| [OpenCode](https://opencode.ai/docs/instructions) | `./install.sh opencode` | `~/.config/opencode/AGENTS.md` |
| [Gemini CLI](https://geminicli.com/docs/cli/gemini-md/) | `./install.sh gemini` | `~/.gemini/GEMINI.md` |

Run `./install.sh --all` to set up all four links.
The scripts use `CODEX_HOME`, `CLAUDE_CONFIG_DIR`, `XDG_CONFIG_HOME`, and
`GEMINI_CLI_HOME` for custom destinations when set to absolute paths.
Gemini CLI still expects the `.gemini` subdirectory under `GEMINI_CLI_HOME`.

If an instruction file exists, the installer preserves it and reports the
conflict with a nonzero exit status.
With `--all`, it still tries the other agents.
To use the guide alongside your existing instructions, copy the relevant
section from `AGENTS.md` into that file.
The detailed guide is available through the shared checkout path.

### Use the guide in one project

For agents that read project-level `AGENTS.md`, add the Rust documentation
section to the project's own `AGENTS.md` and include
`guides/rust-documentation.md` in that project.
This setup works with [GitHub Copilot CLI](https://docs.github.com/en/copilot/how-tos/copilot-cli/customize-copilot/add-custom-instructions)
and [Cursor](https://cursor.com/docs/rules#agentsmd).
This also gives cloud sessions access to the guide when they can read the
project checkout.

### Remove the links

```sh
./uninstall.sh codex
./uninstall.sh --all
```

Use the same destination settings you used for installation.
The uninstaller removes agent instruction links that point to the shared
`AGENTS.md` and keeps the shared checkout available.

## Update or pin a version

From the checkout on `main`, run `git pull --ff-only` to update all linked agents.
Review changes to the instructions before updating, since they apply to all
agents linked to this checkout.
Start a new agent session to load the updated instructions.

To pin the checkout to the initial release, fetch the tags and switch to
`v0.1.0` once it is published.

```sh
git fetch --tags
git switch --detach v0.1.0
```

Run `git switch main` to return to the moving branch.
The links follow the checkout's contents through updates and version changes.
See the [changelog](CHANGELOG.md) for changes in each release.

## Troubleshooting

If you moved the checkout and the shared link is dangling, run the following
from the new location.

```sh
./install.sh --repair codex
```

Use the corresponding agent name or `--all`.
Repair replaces a dangling shared symlink and reconnects any existing agent
links that use it.
If the shared path exists as a file, directory, or link to another live target,
the installer preserves it and reports the conflict.

If Codex reports a warning about `AGENTS.override.md`, review that file in
`~/.codex` or your custom `CODEX_HOME`.
Codex gives a nonempty global override precedence over the linked instructions.
Keep the override if you still need it, or merge the relevant guidance into it.

## Rust documentation

The [Rust documentation style guide](guides/rust-documentation.md) starts with
what callers need to use an API and what maintainers need to preserve it.
It explains where to put examples, how to document failure behavior and unsafe
obligations, and how to check doctests and rendered pages.
The [worked example](guides/rust-documentation.md#worked-example) shows a small
byte reader and verifies that a failed read leaves the unread input intact.

## Contributing

Open an issue or pull request with a specific documentation problem or example.
Put short defaults in `AGENTS.md` and keep rationale and worked examples in
`guides/`.
When changing an install command, try it with a temporary home directory.
When changing examples or links, check the example and its rendered page.
Run the installer and Rust documentation tests from the checkout.

```sh
sh tests/installation.sh
sh tests/rust-documentation.sh
```

The Rust test requires Cargo and checks the worked example directly from the guide.
AI assistance was used to draft the guidelines and implement the installer.

## License

Released under the [MIT License](LICENSE).

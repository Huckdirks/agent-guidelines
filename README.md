# Agent Guidelines

[![CI](https://github.com/Huckdirks/agent-guidelines/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Huckdirks/agent-guidelines/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/Huckdirks/agent-guidelines)](https://github.com/Huckdirks/agent-guidelines/releases/latest)
[![License](https://img.shields.io/github/license/Huckdirks/agent-guidelines)](LICENSE)

Agent Guidelines lets you share coding conventions across projects and coding agents.
A short [`AGENTS.md`](AGENTS.md) gives agents the defaults and tells them when to read each detailed guide.
You can install the instructions once or use them in a single project.

Start with the [Rust guides](guides/rust/README.md) to see how to document API behavior, explain safety requirements, and test examples with rustdoc.

## Table of contents

- [Sections](#sections)
- [Quick start](#quick-start)
- [Choose an agent](#choose-an-agent)
  - [Use the guide in one project](#use-the-guide-in-one-project)
- [Remove the links](#remove-the-links)
- [Update or pin a version](#update-or-pin-a-version)
- [Troubleshooting](#troubleshooting)
- [Contributing](#contributing)
  - [Add a guide](#add-a-guide)
  - [Start a category](#start-a-category)
  - [Check your changes](#check-your-changes)
- [License](#license)

## Sections

| Section | Topics |
| --- | --- |
| [Rust](guides/rust/README.md) | Rustdoc, API contracts, safety, and executable examples |

## Quick start

On macOS or Linux, use Git and a POSIX shell on a filesystem that supports symbolic links.
This example installs the guidelines for Codex.
For other agents, replace the last command with one from [Choose an agent](#choose-an-agent).

```sh
git clone https://github.com/Huckdirks/agent-guidelines.git
cd agent-guidelines
./install.sh codex
```

The installer prints `Linked` followed by the path to the agent's instructions.
Run this check from the checkout to confirm that Codex's instruction file matches the shared copy.

```sh
cmp AGENTS.md "${CODEX_HOME:-$HOME/.codex}/AGENTS.md" &&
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

Copy the [Rust documentation instructions](AGENTS.md#rust-documentation) into your project's `AGENTS.md`.
Copy the [guide](guides/rust/rust-documentation.md) to `guides/rust/rust-documentation.md` relative to that file.
Commit both files so teammates and cloud agents can use the same guidance without a global installation.
This works with agents that read project-level instructions, including [GitHub Copilot CLI](https://docs.github.com/en/copilot/how-tos/copilot-cli/customize-copilot/add-custom-instructions) and [Cursor](https://cursor.com/docs/rules#agentsmd).

## Remove the links

To remove the link for one agent, use its name.
For example, this removes only the Codex link.

```sh
./uninstall.sh codex
```

To remove the links for all four agents, run this command instead.

```sh
./uninstall.sh --all
```

Use the same destination settings you used for installation.
The uninstaller removes agent instruction links that point to the shared
`AGENTS.md` and keeps the shared checkout available.

## Update or pin a version

Review changes before updating because they apply to every agent linked to the checkout.
On `main`, run `git pull --ff-only` to update all linked agents.

To pin the checkout to a [release](https://github.com/Huckdirks/agent-guidelines/releases), fetch the tags and switch to the tag you want.
This example selects `v0.1.0`.

```sh
git fetch --tags
git switch --detach v0.1.0
```

Run `git switch main` to follow the main branch again.
After updating or switching versions, start a new agent session.
See the [changelog](CHANGELOG.md) for changes in each release.

If you copied the `v0.1.0` instructions manually, update the guide paths in your copy of `AGENTS.md` when upgrading.
For project-local copies, move the guide into `guides/rust/` too.
Linked installations pick up the new path automatically.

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

## Contributing

Open an issue or pull request describing the problem and the behavior you want the agent to adopt.

### Add a guide

1. Put the guide in `guides/<category>/<category>-<topic>.md` using lowercase names and hyphens.
   For example, the Rust documentation guide lives at [`guides/rust/rust-documentation.md`](guides/rust/rust-documentation.md).
2. Link the guide from the category README and explain when to use it.
3. Add a short entry to [`AGENTS.md`](AGENTS.md) with the trigger, project and shared paths, and essential defaults.
   Keep detailed reasoning and examples in the guide.
4. Include a practical example and explain how to check the result.

### Start a category

Create a lowercase directory under `guides/` with a README and at least one guide.
Follow the [Rust README](guides/rust/README.md) for the guide table, example, and link back to [Sections](#sections).
Add a row to [Sections](#sections) linking to the new category README.

### Check your changes

Check the rendered Markdown, follow the links, and run the examples you changed.
The installer tests use temporary home directories.
The Rust test requires Cargo and checks the worked example directly from the guide.
Run both tests from the repository root.

```sh
sh tests/installation.sh
sh tests/rust-documentation.sh
```

AI assistance was used to draft the guidelines and implement the installer.

## License

Released under the [MIT License](LICENSE).

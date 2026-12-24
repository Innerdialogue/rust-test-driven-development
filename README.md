# rust-test-driven-development

[![CI](https://github.com/Innerdialogue/rust-test-driven-development/actions/workflows/ci.yml/badge.svg)](https://github.com/Innerdialogue/rust-test-driven-development/actions/workflows/ci.yml)

A portable AI agent skill (`SKILL.md`) for driving **Rust feature work and bug fixes with strict Red-Green-Refactor in Cargo**. It writes the test first (unit test, integration test, doc-test, or compile-time type contract), runs it and confirms it fails for the right reason (an assertion failure or the intended compile error, not a typo or missing import), writes the smallest idiomatic implementation that passes, and then refactors while the unmodified suite stays green under `cargo test`, `cargo check --all-targets`, and `RUSTDOCFLAGS="-D warnings" cargo doc --no-deps`.

## When to use this skill

Use this skill before writing implementation code for any new Rust behaviour, and for every bug fix before touching the fix, including:

- **New behaviour:** new functions, methods, types, modules, and public API behaviour.
- **Bug fixes:** the regression test is the red step, so the bug is reproduced by a failing test before the fix is written.
- **Behaviour changes:** changes to existing code that must be specified by a test first.
- **Refactoring that must preserve behaviour:** lock the current behaviour with tests first if none exist.
- **Doc-tested public APIs:** when the documented example is the contract and a green `cargo test --lib` alone does not prove it.

Exceptions that should be confirmed with the user first: throwaway spikes used only to learn an API (discard the spike, then start with TDD), generated code such as `bindgen` output (test the hand-written wrapper instead), and pure configuration such as `Cargo.toml` or feature lists (verify with the Cargo gates instead). It is not for read-only code review or for performance tuning after the code is correct.

## What's inside

| Path | Purpose |
| --- | --- |
| [`SKILL.md`](SKILL.md) | Core agent workflow: the Iron Law for Rust, diagnosing a red that fails for the right reason, the four Rust test surfaces, the Red-Green-Refactor cycle, bug fixes, anti-patterns and rationalisations, and the verification checklist |
| [`references/red-green-refactor.md`](references/red-green-refactor.md) | The cycle step by step, the Cargo commands for each step, moving from "does not exist" to a real red, minimal green in Rust, safe refactoring, and a worked bug-fix example |
| [`references/test-surfaces.md`](references/test-surfaces.md) | Choosing between unit tests, integration tests, doc-tests, and compile-time type contracts |
| [`references/anti-patterns.md`](references/anti-patterns.md) | Rust TDD anti-patterns, common rationalisations, and red flags that mean stop and start over |
| [`fixtures/verify.sh`](fixtures/verify.sh) | Verification runner for the three red/green fixture pairs, including test parity, expected-fail checks, Clippy, and rustfmt checks |
| [`fixtures/README.md`](fixtures/README.md) | Individual fixture crates, the scenario each pair models, and the expected red and green results |
| [`.github/workflows/ci.yml`](.github/workflows/ci.yml) | Read-only CI (`contents: read`) validating `SKILL.md` frontmatter and running `fixtures/verify.sh` |

## Quick install

Clone or copy this repository as `rust-test-driven-development` into your coding agent's skills directory (keeping `SKILL.md`, `references/`, and `fixtures/` together):

```sh
# Generic / shared agents directory
git clone https://github.com/Innerdialogue/rust-test-driven-development.git .agents/skills/rust-test-driven-development

# Claude Code
git clone https://github.com/Innerdialogue/rust-test-driven-development.git .claude/skills/rust-test-driven-development

# Cursor
git clone https://github.com/Innerdialogue/rust-test-driven-development.git .cursor/skills/rust-test-driven-development
```

Or point your agent directly at [`SKILL.md`](SKILL.md) and describe the Rust feature or bug fix to implement test-first.

## Repository layout

```
rust-test-driven-development/
├── SKILL.md                                # the skill instructions
├── references/
│   ├── anti-patterns.md
│   ├── red-green-refactor.md
│   └── test-surfaces.md
├── fixtures/                               # red/green Cargo fixture crate pairs
│   ├── README.md
│   ├── verify.sh
│   ├── a-unit-integration/                 # red/ and green/
│   ├── b-doctest/                          # red/ and green/
│   └── c-bugfix-regression/                # red/ and green/
├── .github/
│   └── workflows/
│       └── ci.yml                          # read-only CI: metadata check + fixtures/verify.sh
├── README.md
├── AGENTS.md
├── llms.txt
├── LICENSE
└── .gitignore
```

## Prerequisites

- Read and write access to the Rust files being changed, or pasted code for static-only guidance.
- A Rust toolchain with `cargo` and `rustdoc`, needed to watch each test fail and pass and to run the fixture crates.
- A POSIX shell (`sh`) to run the fixture verification script.

Optional tools:

- `cargo-clippy` (`clippy`), for lint checks (`cargo clippy --all-targets -- -D warnings`).
- `rustfmt` (`cargo fmt`), for formatting checks (`cargo fmt --all --check`).

The fixtures were tested with `rustc 1.85.1` / `cargo 1.85.1` and `rustc 1.100.1` / `cargo 1.100.1`. All fixture crates use edition 2021 and have zero external dependencies.

## Running the fixture tests

From the repository root:

```sh
sh fixtures/verify.sh
```

The script gives each crate its own target directory inside a private `mktemp -d` root, so an inherited or shared `CARGO_TARGET_DIR` is never used, modified, or cleaned, and it removes that temporary root afterwards. It builds offline (`CARGO_NET_OFFLINE=true`) and allows zero compiler warnings on the checks that are expected to pass.

Each fixture is a red/green pair of zero-dependency crates (edition 2021) with distinct `[package]` names. The two crates in a pair share the same `[lib]` name and a byte-for-byte identical test suite, which the script checks with `cmp`, so only the implementation differs. Each expected failure runs exactly one test target (`--test spec`, `--doc`, or `--test regression`), so Cargo cannot stop before the expected failure is reported, and it counts only if the command exits with status 101 and the output contains every expected assertion string.

- **A, `a-unit-integration`:** `sliding_windows(&items, size)` returns an iterator of contiguous windows. Both crates share `tests/spec.rs` (6 tests). `red` is a compiling stub whose iterator yields nothing, so `cargo check --all-targets` must pass while `cargo test --test spec` must fail (exit 101) with `size-3 windows must slide one element at a time`. `green` is the minimal iterator implementation and must pass `cargo test` and rustdoc with `-D warnings`.
- **B, `b-doctest`:** `initials(name)` returns the uppercase first letter of each word, and the doc-test example on `initials` is the spec. `red` takes the first byte of each word and uppercases ASCII only, so `cargo test --lib` must pass while `cargo test --doc` must fail (exit 101) with `initials keep whole Unicode characters and uppercase them`. This shows why a green `cargo test --lib` does not prove documented public behaviour. `green` uses `split_whitespace`, `chars().next()`, and `char::to_uppercase`, and must pass `cargo test --lib`, `cargo test --doc`, and rustdoc with `-D warnings`.
- **C, `c-bugfix-regression`:** `truncate_with_ellipsis(text, max_chars)` shortens display text, but the limit was applied to bytes. Both crates share `tests/regression.rs` (5 tests). `red` is the buggy byte-based implementation, which backs off to a char boundary so it never panics, so `cargo check --all-targets` must pass while `cargo test --test regression` must fail (exit 101) with `truncation counts characters, not bytes, and never splits a character`. `green` counts characters with `char_indices().nth(max_chars)` and must pass `cargo test` and rustdoc with `-D warnings`.

When `cargo clippy` is installed, the script runs `cargo clippy --all-targets -- -D warnings` on all six crates. When `cargo fmt` is installed, it runs `cargo fmt --all --check` on all six crates. If either tool is missing, the script prints `SKIP` for those checks.

Running `cargo` in the fixtures generates `Cargo.lock` files. `verify.sh` records any lockfiles that already existed, removes only newly created ones, and restores any pre-existing one that Cargo rewrote, byte-for-byte, when it exits or is interrupted. `**/Cargo.lock` is also listed in `.gitignore`.

Individual fixtures are described in [`fixtures/README.md`](fixtures/README.md).

## Continuous integration

[`.github/workflows/ci.yml`](.github/workflows/ci.yml) runs on pushes and pull requests to `main` with read-only repository permissions (`contents: read`). It checks that `SKILL.md` has valid frontmatter with non-empty `name` and `description` fields, prints the Rust toolchain, rustdoc, Clippy, and rustfmt versions, runs `sh fixtures/verify.sh`, and confirms that no `Cargo.lock` or `target/` directory is left behind. Because `verify.sh` runs the Clippy and `cargo fmt` checks itself whenever those tools are installed, they are covered by that same run on runners that have Clippy and rustfmt.

## Tested Hosts

Cross-host assistant testing: **Not yet tested**.

| Host | Status |
| --- | --- |
| Claude Code | Not yet tested |
| Cursor | Not yet tested |
| Codex | Not yet tested |
| Other `SKILL.md`-compatible agents | Not yet tested |

The fixtures were verified locally with `rustc 1.85.1` / `cargo 1.85.1` and `rustc 1.100.1` / `cargo 1.100.1` (the 1.100.1 run included Clippy and rustfmt checks). No assistant-level evaluation or A/B benchmark of the skill has been run.

## Attribution

Inspired by [`skills/test-driven-development/SKILL.md`](https://github.com/obra/superpowers/blob/main/skills/test-driven-development/SKILL.md) in [obra/superpowers](https://github.com/obra/superpowers) (MIT licence, `Copyright (c) 2025 Jesse Vincent`). The Iron Law ("no production code without a failing test first"), the Red-Green-Refactor cycle with mandatory verification of red and green, the guidance on good tests, and the list of common rationalisations come from that skill. The Rust-specific workflow (Cargo test surfaces, right-reason red diagnosis for compiler errors, type-contract tests, Cargo verification gates), the reference documents, and the fixtures were written for this repository.

## Licence

[MIT](LICENSE). Copyright (c) 2026 innerdialogue.

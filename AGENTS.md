# rust-test-driven-development: agent instructions

## Purpose

This repository packages the `rust-test-driven-development` agent skill: it drives Rust feature work and bug fixes with strict Red-Green-Refactor in Cargo, writing the test first, confirming it fails for the right reason, writing the smallest idiomatic implementation that passes, and refactoring while the unmodified suite stays green.

## Repository layout

```
rust-test-driven-development/
├── SKILL.md                  # the skill instructions (YAML frontmatter + workflow)
├── README.md                 # usage, install, prerequisites, fixture commands, attribution
├── AGENTS.md                 # this file
├── llms.txt                  # machine-readable index of the skill and reference files
├── references/               # supporting guides loaded by SKILL.md
│   ├── red-green-refactor.md
│   ├── test-surfaces.md
│   └── anti-patterns.md
├── fixtures/                 # red/green Cargo fixture crate pairs
│   ├── README.md             # what each fixture models
│   ├── verify.sh             # verification runner
│   ├── a-unit-integration/         # red/ and green/
│   ├── b-doctest/                  # red/ and green/
│   └── c-bugfix-regression/        # red/ and green/
├── .github/workflows/ci.yml  # read-only CI: SKILL.md frontmatter check + fixtures/verify.sh
├── LICENSE                   # MIT licence
└── .gitignore
```

## Verifying changes

```sh
sh fixtures/verify.sh
```

The script gives every Cargo invocation its own isolated temporary `CARGO_TARGET_DIR` inside a private `mktemp -d` root, so an inherited or shared `CARGO_TARGET_DIR` is never used, and removes that temporary directory afterwards. Cargo may generate `Cargo.lock` files; the script removes only the lockfiles newly created by the run and leaves pre-existing ones alone. Do not commit `target/` or `Cargo.lock`. Some fixtures are designed to fail, and the script passes only when those expected failures happen exactly as designed (see [`fixtures/README.md`](fixtures/README.md)).

## Rules for agents editing this repository

- Keep the `SKILL.md` YAML frontmatter valid: `name` must stay `rust-test-driven-development` (matching the folder and repository), and `description` must stay non-empty and trigger-focused (when an agent should use the skill).
- Preserve expected-fail versus expected-pass fixture semantics:
  - Every `green/` crate must pass its tests (`cargo test`, plus `cargo test --doc` for B) and rustdoc with `-D warnings`.
  - Every `red/` crate must compile with `cargo check --all-targets` (B `red` also passes `cargo test --lib`) but must fail its single expected test target (exit 101) with the expected assertion message: A `--test spec`, B `--doc`, C `--test regression`.
  - Each red/green pair's shared test suite (`tests/spec.rs`, the doc-test block, `tests/regression.rs`) must stay byte-for-byte identical.
- Do not weaken `fixtures/verify.sh` checks to make a run pass; fix the cause instead.
- Keep CI read-only: [`.github/workflows/ci.yml`](.github/workflows/ci.yml) must keep `permissions: contents: read`, with no deploy steps or secrets.
- Preserve the licence and attribution notices in `LICENSE`, `SKILL.md`, and the README Attribution section.
- Use `Innerdialogue` / `innerdialogue` only for the owner or author; never add personal names, emails, or private URLs.

# Fixtures for rust-test-driven-development

Original, self-contained Cargo crates with zero external dependencies. They build
offline with `rustc 1.85.1` / `cargo 1.85.1`, use `edition = "2021"` and
`publish = false`, and every crate has a distinct `[package] name`.

Run: `sh fixtures/verify.sh`

Each pair has a `red/` crate (test written, implementation missing or buggy) and a
`green/` crate (minimal implementation). The test suite is shared and unmodified
between red and green, so only the implementation differs.

## Pair A — Unit/integration Red-Green (`a-unit-integration/`)

`sliding_windows(&items, size)` returns an iterator of contiguous windows.

| Crate dir | `[package] name` | `[lib] name` |
|-----------|------------------|---------------|
| `red/` | `tdd_a_window_red` | `tdd_a_window` |
| `green/` | `tdd_a_window_green` | `tdd_a_window` |

Both crates share byte-for-byte identical `tests/spec.rs` (6 tests: sliding
contents, window equal to input length, window larger than input, zero size,
fused exhaustion, `ExactSizeIterator::len`).

- `red`: compiling stub whose iterator yields nothing. `cargo check --all-targets`
  passes; `cargo test --test spec` exits 101 with
  `assertion `left == right` failed: size-3 windows must slide one element at a time`
  and `test result: FAILED. 2 passed; 4 failed`.
- `green`: minimal iterator implementation. `cargo test` passes (1 unit + 6 spec
  tests); `RUSTDOCFLAGS="-D warnings" cargo doc --no-deps` passes.

## Pair B — Doc-test Red-Green (`b-doctest/`)

`initials(name)` returns the uppercase first letter of each word. The spec is
the doc-test example on `initials`.

| Crate dir | `[package] name` | `[lib] name` |
|-----------|------------------|---------------|
| `red/` | `tdd_b_initials_red` | `tdd_b_initials` |
| `green/` | `tdd_b_initials_green` | `tdd_b_initials` |

The doc-test block is identical in both crates (checked by `verify.sh`).

- `red`: takes the first *byte* of each word and uppercases ASCII only.
  `cargo test --lib` passes (2 ASCII unit tests); `cargo test --doc` exits 101 with
  `assertion `left == right` failed: initials keep whole Unicode characters and uppercase them`,
  `left: "ÃV"`, `right: "ÉV"`, and `doctest failed`. This shows why a green
  `cargo test --lib` does not prove documented public behaviour.
- `green`: uses `split_whitespace`, `chars().next()` and `char::to_uppercase`.
  `cargo test --lib`, `cargo test --doc`, and rustdoc with `-D warnings` pass.

## Pair C — Bug-fix regression Red-Green (`c-bugfix-regression/`)

`truncate_with_ellipsis(text, max_chars)` shortens display text. Bug report:
the limit was applied to bytes.

| Crate dir | `[package] name` | `[lib] name` |
|-----------|------------------|---------------|
| `red/` | `tdd_c_truncate_red` | `tdd_c_truncate` |
| `green/` | `tdd_c_truncate_green` | `tdd_c_truncate` |

Both crates share byte-for-byte identical `tests/regression.rs` (5 tests).

- `red`: buggy byte-based implementation that backs off to a char boundary (so it
  never panics, it just returns wrong results). `cargo check --all-targets` passes;
  `cargo test --test regression` exits 101 with
  `assertion `left == right` failed: truncation counts characters, not bytes, and never splits a character`,
  `left: "hé..."`, `right: "hél..."`, and `test result: FAILED. 2 passed; 3 failed`.
- `green`: counts characters with `char_indices().nth(max_chars)`. `cargo test`
  and rustdoc with `-D warnings` pass.

## `verify.sh`

- POSIX `sh` (works with `dash`), `set -eu`, `CARGO_NET_OFFLINE=true`.
- Every cargo invocation uses a private `mktemp -d` directory as `CARGO_TARGET_DIR`,
  so neither a caller's shared `CARGO_TARGET_DIR` nor the repo receives build output.
- Records and snapshots every pre-existing `Cargo.lock` under `fixtures/`. A `trap`
  on `EXIT INT TERM` restores any pre-existing lockfile Cargo rewrote (byte-for-byte),
  deletes only newly generated lockfiles, removes any `target/` inside the fixtures,
  and deletes the temporary directory.
- Checks shared test parity with `cmp` (A, C), identical doc-test blocks (B),
  shared `[lib]` names, and distinct `[package]` names.
- Expected passes must exit 0 with no `warning` lines. Expected failures must exit
  exactly 101 and contain every listed assertion string. Each expected failure runs
  exactly one test target (`--test spec`, `--doc`, `--test regression`).
- Runs `cargo clippy --all-targets -- -D warnings` and `cargo fmt --all --check`
  on all six crates only when installed; otherwise prints `SKIP`.

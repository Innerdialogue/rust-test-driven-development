#!/bin/sh
# Verifies the rust-test-driven-development fixtures. POSIX sh + cargo only; offline.
# Exit 0 if every expected-pass and expected-fail check matches expectations, 1 otherwise.
# - Uses a private mktemp -d root as CARGO_TARGET_DIR for every cargo invocation,
#   so neither a caller's shared CARGO_TARGET_DIR nor the repo receives build output.
# - Records and snapshots pre-existing Cargo.lock files anywhere under fixtures/;
#   on exit/interrupt/termination removes ONLY newly generated Cargo.lock files
#   and restores any pre-existing one that Cargo rewrote, byte-for-byte.
# - Verifies that each red/green pair shares a byte-for-byte identical test suite
#   (and [lib] name), so only the implementation differs.
# - Each expected failure runs ONE test target (e.g. cargo test --test spec,
#   cargo test --doc, cargo test --test regression) so Cargo cannot
#   short-circuit before the expected failure is reported.
# - An expected failure counts only if the command exits with the exact expected
#   status (101) AND its output contains every expected assertion string.
CRATE_DIRS="
a-unit-integration/red
a-unit-integration/green
b-doctest/red
b-doctest/green
c-bugfix-regression/red
c-bugfix-regression/green
"

set -eu
cd "$(dirname "$0")" || exit 1
fails=0

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/rtdd-verify.XXXXXX") || exit 1
preexisting_locks="$tmp_root/preexisting_locks"
: > "$preexisting_locks"
mkdir -p "$tmp_root/locks"

snapshot_name() {
  printf '%s' "$1" | tr '/: ' '___'
}

find . -name Cargo.lock -type f | sed 's#^\./##' | sort > "$tmp_root/found_locks"
while IFS= read -r lock; do
  [ -n "$lock" ] || continue
  printf '%s\n' "$lock" >> "$preexisting_locks"
  cp "$lock" "$tmp_root/locks/$(snapshot_name "$lock").lock"
done < "$tmp_root/found_locks"

cleanup() {
  while IFS= read -r lock; do
    [ -n "$lock" ] || continue
    saved="$tmp_root/locks/$(snapshot_name "$lock").lock"
    if [ -f "$saved" ] && ! cmp -s "$saved" "$lock"; then
      cp "$saved" "$lock"
    fi
  done < "$preexisting_locks"
  find . -name Cargo.lock -type f | sed 's#^\./##' > "$tmp_root/now_locks" 2>/dev/null || true
  while IFS= read -r lock; do
    [ -n "$lock" ] || continue
    if ! grep -qxF "$lock" "$preexisting_locks" 2>/dev/null; then
      rm -f "$lock"
    fi
  done < "$tmp_root/now_locks"
  find . -name target -type d -prune -exec rm -rf {} + 2>/dev/null || true
  rm -rf "$tmp_root"
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

export CARGO_NET_OFFLINE=true

has_clippy=0
if cargo clippy --version >/dev/null 2>&1; then
  has_clippy=1
fi
has_fmt=0
if cargo fmt --version >/dev/null 2>&1; then
  has_fmt=1
fi

target_for() {
  printf '%s/%s' "$tmp_root" "$(printf '%s' "$1" | tr '/: ' '___')"
}

# run_gate DIR LABEL EXPECT(pass|fail) [EXPECTED_TEXT...] -- COMMAND...
run_gate() {
  dir=$1
  label=$2
  expect=$3
  shift 3
  texts=""
  while [ "$#" -gt 0 ] && [ "$1" != "--" ]; do
    texts="$texts
$1"
    shift
  done
  shift
  crate_target=$(target_for "$dir")
  set +e
  out=$(cd "$dir" && CARGO_TARGET_DIR="$crate_target" "$@" 2>&1)
  code=$?
  set -e

  ok=1
  if [ "$expect" = "pass" ]; then
    [ "$code" -eq 0 ] || ok=0
  else
    [ "$code" -eq 101 ] || ok=0
  fi
  missing=""
  old_ifs=$IFS
  IFS='
'
  for t in $texts; do
    if ! printf '%s\n' "$out" | grep -qF -- "$t"; then
      ok=0
      missing="$missing [$t]"
    fi
  done
  IFS=$old_ifs

  if [ "$ok" -eq 1 ]; then
    if [ "$expect" = "pass" ]; then
      echo "OK    $label (expected pass, exit $code)"
    else
      echo "OK    $label (expected fail, exit $code, assertion matched)"
    fi
  else
    echo "BAD   $label (unexpected result: exit $code, expected $expect)${missing:+; missing text:$missing}"
    printf '%s\n' "$out" | sed 's/^/      /'
    fails=$((fails + 1))
  fi

  if [ "$expect" = "pass" ] && printf '%s\n' "$out" | grep -q '^warning'; then
    echo "WARN  $label produced warnings"
    fails=$((fails + 1))
  fi
}

check_parity() {
  if [ -f "$1" ] && [ -f "$2" ] && cmp -s "$1" "$2"; then
    echo "OK    $3 (identical files)"
  else
    echo "BAD   $3 (files differ or missing: $1 vs $2)"
    fails=$((fails + 1))
  fi
}

echo "== Toolchain"
rustc --version
cargo --version

check_bad() { # message
  echo "BAD   $1"
  fails=$((fails + 1))
}

lib_name() {
  sed -n '/^\[lib\]/,/^\[/s/^name = "\(.*\)"/\1/p' "$1/Cargo.toml"
}

check_lib_name() { # red_dir green_dir label
  a=$(lib_name "$1")
  b=$(lib_name "$2")
  if [ -n "$a" ] && [ "$a" = "$b" ]; then
    echo "OK    $3 (shared [lib] name $a)"
  else
    check_bad "$3 ([lib] names differ or missing: '$a' vs '$b')"
  fi
}

echo "== Fixture parity and distinct package names"
check_parity a-unit-integration/red/tests/spec.rs a-unit-integration/green/tests/spec.rs \
  "A shared tests/spec.rs"
check_parity c-bugfix-regression/red/tests/regression.rs \
  c-bugfix-regression/green/tests/regression.rs "C shared tests/regression.rs"
# Pair B keeps its spec in the doc-test inside src/lib.rs; the doc block must match.
for side in red green; do
  sed -n '/^\/\/\/ ```$/,/^\/\/\/ ```$/p' "b-doctest/$side/src/lib.rs" \
    > "$tmp_root/b_doc_$side"
done
if [ -s "$tmp_root/b_doc_red" ] && cmp -s "$tmp_root/b_doc_red" "$tmp_root/b_doc_green"; then
  echo "OK    B shared doc-test example (identical doc block)"
else
  check_bad "B shared doc-test example (doc blocks differ, missing, or empty)"
fi
if cmp -s b-doctest/red/src/lib.rs b-doctest/green/src/lib.rs; then
  check_bad "B red and green src/lib.rs are identical (implementations must differ)"
else
  echo "OK    B red and green implementations differ"
fi
check_lib_name a-unit-integration/red a-unit-integration/green "A [lib] name"
check_lib_name b-doctest/red b-doctest/green "B [lib] name"
check_lib_name c-bugfix-regression/red c-bugfix-regression/green "C [lib] name"

pkg_names=""
for dir in $CRATE_DIRS; do
  pkg_names="$pkg_names
$(sed -n 's/^name = "\(.*\)"/\1/p' "$dir/Cargo.toml" | head -n 1)"
done
total=$(printf '%s\n' "$pkg_names" | sed '/^$/d' | wc -l | tr -d ' ')
uniq_total=$(printf '%s\n' "$pkg_names" | sed '/^$/d' | sort -u | wc -l | tr -d ' ')
if [ "$total" -eq 6 ] && [ "$uniq_total" -eq 6 ]; then
  echo "OK    6 fixture crates have distinct [package] names"
else
  check_bad "package names: $total found, $uniq_total distinct (expected 6 and 6)"
fi

echo "== A: unit/integration Red-Green (sliding windows)"
run_gate a-unit-integration/red "A red: cargo check --all-targets (compiles cleanly)" pass -- \
  cargo check --all-targets
run_gate a-unit-integration/red "A red: cargo test --test spec" fail \
  'assertion `left == right` failed: size-3 windows must slide one element at a time' \
  'test result: FAILED. 2 passed; 4 failed' \
  -- cargo test --test spec
run_gate a-unit-integration/green "A green: cargo test" pass -- cargo test
run_gate a-unit-integration/green "A green: RUSTDOCFLAGS=-D warnings cargo doc --no-deps" pass -- \
  env RUSTDOCFLAGS="-D warnings" cargo doc --no-deps

echo "== B: doc-test Red-Green (Unicode initials)"
run_gate b-doctest/red "B red: cargo test --lib (unit tests green)" pass \
  'test result: ok. 2 passed; 0 failed' \
  -- cargo test --lib
run_gate b-doctest/red "B red: cargo test --doc" fail \
  'assertion `left == right` failed: initials keep whole Unicode characters and uppercase them' \
  'left: "ÃV"' \
  'right: "ÉV"' \
  'doctest failed' \
  -- cargo test --doc
run_gate b-doctest/green "B green: cargo test --lib" pass -- cargo test --lib
run_gate b-doctest/green "B green: cargo test --doc" pass \
  'test result: ok. 1 passed; 0 failed' \
  -- cargo test --doc
run_gate b-doctest/green "B green: RUSTDOCFLAGS=-D warnings cargo doc --no-deps" pass -- \
  env RUSTDOCFLAGS="-D warnings" cargo doc --no-deps

echo "== C: bug-fix regression Red-Green (UTF-8 truncation)"
run_gate c-bugfix-regression/red "C red: cargo check --all-targets (compiles cleanly)" pass -- \
  cargo check --all-targets
run_gate c-bugfix-regression/red "C red: cargo test --test regression" fail \
  'assertion `left == right` failed: truncation counts characters, not bytes, and never splits a character' \
  'left: "hé..."' \
  'right: "hél..."' \
  'test result: FAILED. 2 passed; 3 failed' \
  -- cargo test --test regression
run_gate c-bugfix-regression/green "C green: cargo test" pass -- cargo test
run_gate c-bugfix-regression/green "C green: RUSTDOCFLAGS=-D warnings cargo doc --no-deps" pass -- \
  env RUSTDOCFLAGS="-D warnings" cargo doc --no-deps

echo "== Optional tools"
OPTIONAL_DIRS="$CRATE_DIRS"
for dir in $OPTIONAL_DIRS; do
  if [ "$has_clippy" -eq 1 ]; then
    run_gate "$dir" "$dir clippy --all-targets -- -D warnings" pass -- \
      cargo clippy --all-targets -- -D warnings
  else
    echo "SKIP  $dir clippy (cargo clippy not installed)"
  fi
  if [ "$has_fmt" -eq 1 ]; then
    set +e
    out=$(cd "$dir" && cargo fmt --all --check 2>&1)
    code=$?
    set -e
    if [ "$code" -eq 0 ]; then
      echo "OK    $dir fmt --check (expected pass, exit 0)"
    else
      echo "BAD   $dir fmt --check (unexpected exit $code)"
      printf '%s\n' "$out" | sed 's/^/      /'
      fails=$((fails + 1))
    fi
  else
    echo "SKIP  $dir fmt (cargo fmt not installed)"
  fi
done

echo
if [ "$fails" -eq 0 ]; then
  echo "All fixture checks matched expectations."
  exit 0
fi
echo "$fails fixture check(s) did not match expectations."
exit 1

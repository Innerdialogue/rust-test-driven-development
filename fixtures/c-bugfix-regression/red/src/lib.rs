//! Shorten user-facing text for display.
//!
//! RED state: reproduces the bug report "truncating accented text panics or
//! cuts too early". The limit is applied to bytes, so the shared
//! `tests/regression.rs` fails on multi-byte input.

/// Returns `text` unchanged when it is at most `max_chars` long, otherwise the
/// first `max_chars` characters followed by `"..."`.
pub fn truncate_with_ellipsis(text: &str, max_chars: usize) -> String {
    if text.len() <= max_chars {
        return text.to_owned();
    }
    let mut end = max_chars;
    while !text.is_char_boundary(end) {
        end -= 1;
    }
    format!("{}...", &text[..end])
}

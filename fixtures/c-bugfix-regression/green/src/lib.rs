//! Shorten user-facing text for display.

/// Returns `text` unchanged when it is at most `max_chars` long, otherwise the
/// first `max_chars` characters followed by `"..."`.
///
/// The limit counts Unicode scalar values, so multi-byte characters are never
/// split.
pub fn truncate_with_ellipsis(text: &str, max_chars: usize) -> String {
    match text.char_indices().nth(max_chars) {
        Some((end, _)) => format!("{}...", &text[..end]),
        None => text.to_owned(),
    }
}

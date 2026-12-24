//! Build short display labels from names.
//!
//! RED state: the doc-test example below describes the wanted behaviour, but
//! the implementation takes the first byte of each word and uppercases ASCII
//! only, so `cargo test --doc` fails while the ASCII unit tests stay green.

/// Returns the uppercase initials of each whitespace-separated word.
///
/// ```
/// use tdd_b_initials::initials;
///
/// assert_eq!(
///     initials("ada lovelace"),
///     "AL",
///     "initials are the uppercased first letter of each word"
/// );
/// assert_eq!(
///     initials("  grace   brewster   hopper "),
///     "GBH",
///     "runs of whitespace do not produce empty initials"
/// );
/// assert_eq!(
///     initials("élan vital"),
///     "ÉV",
///     "initials keep whole Unicode characters and uppercase them"
/// );
/// ```
pub fn initials(name: &str) -> String {
    name.split(' ')
        .filter_map(|word| word.as_bytes().first())
        .map(|byte| byte.to_ascii_uppercase() as char)
        .collect()
}

#[cfg(test)]
mod tests {
    use super::initials;

    #[test]
    fn ascii_name_gives_ascii_initials() {
        assert_eq!(initials("ada lovelace"), "AL");
    }

    #[test]
    fn empty_name_gives_empty_initials() {
        assert_eq!(initials(""), "");
    }
}

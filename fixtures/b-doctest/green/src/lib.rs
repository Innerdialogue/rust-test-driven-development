//! Build short display labels from names.
//!
//! GREEN state: initials are taken per Unicode scalar value and uppercased
//! with Unicode rules, so the doc-test example and the unit tests pass.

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
    name.split_whitespace()
        .filter_map(|word| word.chars().next())
        .flat_map(char::to_uppercase)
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

use tdd_c_truncate::truncate_with_ellipsis;

#[test]
fn short_ascii_is_unchanged() {
    assert_eq!(
        truncate_with_ellipsis("hello", 10),
        "hello",
        "text within the limit is returned unchanged"
    );
}

#[test]
fn long_ascii_is_cut_and_marked() {
    assert_eq!(
        truncate_with_ellipsis("hello world", 5),
        "hello...",
        "text over the limit keeps max_chars characters and gains an ellipsis"
    );
}

#[test]
fn multibyte_cut_never_splits_a_character() {
    assert_eq!(
        truncate_with_ellipsis("héllo wörld", 3),
        "hél...",
        "truncation counts characters, not bytes, and never splits a character"
    );
}

#[test]
fn multibyte_text_within_character_limit_is_unchanged() {
    assert_eq!(
        truncate_with_ellipsis("naïve café", 10),
        "naïve café",
        "a limit measured in characters must not cut text that fits"
    );
}

#[test]
fn exact_limit_is_unchanged() {
    assert_eq!(
        truncate_with_ellipsis("日本語", 3),
        "日本語",
        "text exactly at the character limit is returned unchanged"
    );
}

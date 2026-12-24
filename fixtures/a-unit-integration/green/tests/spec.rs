use tdd_a_window::sliding_windows;

#[test]
fn windows_cover_every_full_slice() {
    let items = [1, 2, 3, 4, 5];
    let windows: Vec<&[i32]> = sliding_windows(&items, 3).collect();
    assert_eq!(
        windows,
        vec![&[1, 2, 3][..], &[2, 3, 4][..], &[3, 4, 5][..]],
        "size-3 windows must slide one element at a time"
    );
}

#[test]
fn window_equal_to_input_length_yields_one_window() {
    let items = [7, 8, 9];
    let windows: Vec<&[i32]> = sliding_windows(&items, 3).collect();
    assert_eq!(
        windows,
        vec![&[7, 8, 9][..]],
        "a window as long as the input yields exactly one window"
    );
}

#[test]
fn window_larger_than_input_yields_nothing() {
    let items = [1, 2];
    assert_eq!(
        sliding_windows(&items, 3).count(),
        0,
        "no window fits when the window is larger than the input"
    );
}

#[test]
fn zero_size_window_yields_nothing() {
    let items = [1, 2, 3];
    assert_eq!(
        sliding_windows(&items, 0).count(),
        0,
        "a zero-size window is never yielded"
    );
}

#[test]
fn iterator_is_fused_after_exhaustion() {
    let items = [1, 2];
    let mut windows = sliding_windows(&items, 1);
    assert_eq!(windows.next(), Some(&[1][..]));
    assert_eq!(windows.next(), Some(&[2][..]));
    assert_eq!(windows.next(), None);
    assert_eq!(
        windows.next(),
        None,
        "an exhausted window iterator keeps returning None"
    );
}

#[test]
fn iterator_reports_exact_remaining_length() {
    let items = [1, 2, 3, 4, 5];
    let mut windows = sliding_windows(&items, 2);
    assert_eq!(
        windows.len(),
        4,
        "5 items with size-2 windows give 4 windows"
    );
    windows.next();
    assert_eq!(windows.len(), 3, "len shrinks by one after each next");
}

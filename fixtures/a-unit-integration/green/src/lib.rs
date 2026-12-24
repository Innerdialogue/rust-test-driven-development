//! Sliding windows over a slice.

/// An iterator over contiguous windows of `size` elements.
#[derive(Debug, Clone)]
pub struct Windows<'a, T> {
    items: &'a [T],
    size: usize,
    start: usize,
}

impl<'a, T> Windows<'a, T> {
    fn remaining(&self) -> usize {
        if self.size == 0 || self.size > self.items.len() {
            return 0;
        }
        (self.items.len() - self.size + 1).saturating_sub(self.start)
    }
}

impl<'a, T> Iterator for Windows<'a, T> {
    type Item = &'a [T];

    fn next(&mut self) -> Option<Self::Item> {
        if self.remaining() == 0 {
            return None;
        }
        let window = &self.items[self.start..self.start + self.size];
        self.start += 1;
        Some(window)
    }

    fn size_hint(&self) -> (usize, Option<usize>) {
        let remaining = self.remaining();
        (remaining, Some(remaining))
    }
}

impl<T> ExactSizeIterator for Windows<'_, T> {
    fn len(&self) -> usize {
        self.remaining()
    }
}

impl<T> std::iter::FusedIterator for Windows<'_, T> {}

/// Returns an iterator over contiguous windows of `size` elements, sliding one
/// element at a time.
///
/// Yields nothing when `size` is zero or larger than `items`.
pub fn sliding_windows<T>(items: &[T], size: usize) -> Windows<'_, T> {
    Windows {
        items,
        size,
        start: 0,
    }
}

#[cfg(test)]
mod tests {
    use super::sliding_windows;

    #[test]
    fn ascii_words_are_windowed() {
        let words = ["red", "green", "refactor"];
        let pairs: Vec<&[&str]> = sliding_windows(&words, 2).collect();
        assert_eq!(
            pairs,
            vec![&["red", "green"][..], &["green", "refactor"][..]]
        );
    }
}

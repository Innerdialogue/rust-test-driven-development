//! Sliding windows over a slice.
//!
//! RED state: the public API exists so the spec compiles, but it always returns
//! no windows. The shared `tests/spec.rs` therefore fails on its assertions.

/// An iterator over contiguous windows of `size` elements.
#[derive(Debug, Clone)]
pub struct Windows<'a, T> {
    items: &'a [T],
    size: usize,
}

impl<'a, T> Iterator for Windows<'a, T> {
    type Item = &'a [T];

    fn next(&mut self) -> Option<Self::Item> {
        let _ = (self.items, self.size);
        None
    }
}

impl<T> ExactSizeIterator for Windows<'_, T> {
    fn len(&self) -> usize {
        0
    }
}

/// Returns an iterator over contiguous windows of `size` elements, sliding one
/// element at a time.
pub fn sliding_windows<T>(items: &[T], size: usize) -> Windows<'_, T> {
    Windows { items, size }
}

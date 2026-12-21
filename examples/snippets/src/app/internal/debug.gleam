//// Debug helpers, for the coverage exclusion snippet. The snippet excludes
//// this folder from coverage.

/// The text that a debug line starts with.
///
/// ## Example
///
/// ```gleam
/// import app/internal/debug.{prefix}
///
/// pub fn demonstrate() {
///   prefix()
/// }
/// ```
pub fn prefix() -> String {
  "debug: "
}

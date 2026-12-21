//// Arithmetic examples used by the introductory tests.

/// Add two numbers
///
/// ## Example
///
/// ```gleam
/// import snippets.{add}
///
/// pub fn demonstrate() {
///   add(2, 3)
/// }
/// ```
pub fn add(a: Int, b: Int) -> Int {
  a + b
}

/// Divide two numbers, returning an error for division by zero
///
/// ## Example
///
/// ```gleam
/// import snippets.{divide}
///
/// pub fn demonstrate() {
///   divide(8, 2)
/// }
/// ```
pub fn divide(a: Int, b: Int) -> Result(Int, String) {
  case b {
    0 -> Error("Cannot divide by zero")
    _ -> Ok(a / b)
  }
}

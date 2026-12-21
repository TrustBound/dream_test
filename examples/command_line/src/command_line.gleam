//// A command-line program. `greet <name>` prints a greeting. Any other
//// command prints the usage to stderr and ends the BEAM with exit code 1.

import gleam/io.{println, println_error}

/// Read the command line and print a greeting or a usage error.
///
/// ## Example
///
/// ```gleam
/// import command_line.{main}
///
/// pub fn demonstrate() {
///   main()
/// }
/// ```
pub fn main() -> Nil {
  run(arguments())
}

/// Run one command.
///
/// ## Example
///
/// ```gleam
/// import command_line.{run}
///
/// pub fn demonstrate() {
///   run(["greet", "Ada"])
/// }
/// ```
pub fn run(arguments: List(String)) -> Nil {
  case arguments {
    ["greet", name] -> println("Hello, " <> name <> "!")
    _ -> fail("usage: greet <name>")
  }
}

fn fail(message: String) -> Nil {
  println_error(message)
  halt(1)
}

@external(erlang, "command_line_ffi", "arguments")
fn arguments() -> List(String)

@external(erlang, "erlang", "halt")
fn halt(code: Int) -> Nil

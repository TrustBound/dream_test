//// A command-line program. `greet <name>` prints a greeting. Any other
//// command prints the usage to stderr and ends the BEAM with exit code 1.

import gleam/io.{println, println_error}

pub fn main() -> Nil {
  run(arguments())
}

/// Run one command.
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

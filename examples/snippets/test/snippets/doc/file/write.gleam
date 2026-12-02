import dream_test/file.{error_to_string, write}
import dream_test/process.{unique_port}
import gleam/int.{to_string}
import gleam/result.{map_error}

fn temporary_path() -> String {
  "build/tmp/file_example_" <> to_string(unique_port()) <> ".txt"
}

pub fn write_a_greeting() -> Result(Nil, String) {
  let path = temporary_path()

  write(path, "hello") |> map_error(error_to_string)
}

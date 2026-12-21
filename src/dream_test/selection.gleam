//// The `--only` option of the command line: `gleam test -- --only "<path>"`.
////
//// A path is the names of a test, from the suite name to the test name,
//// joined with `/`. The path of a group or a suite stops at its name and
//// selects all the tests inside it. In a name, `\/` is a `/` and `\\` is a
//// `\`.
////
//// The runner reads the option, and the text reporters print the command
//// that runs one failed test alone.

import gleam/int.{compare, min}
import gleam/list.{
  any, contains, flat_map, fold, length, map, reverse, sort, take, unique,
}
import gleam/order.{type Order}
import gleam/result
import gleam/string.{concat, join, to_graphemes}

/// One `--only` path: the text from the command line and the names in it.
pub type OnlyPath {
  /// The original spelling and the unescaped suite, group and test names.
  OnlyPath(text: String, names: List(String))
}

/// A command line that cannot select tests. Hosts can check this before running a suite.
pub type SelectionError {
  /// The last option had no argument.
  MissingArgument
  /// The option was followed by an empty string.
  EmptyPath
  /// The original path contains a backslash without an escapable character.
  InvalidEscape(text: String)
  /// Each of these requested paths matched none of the available test names.
  UnknownPaths(unmatched: List(OnlyPath), available: List(List(String)))
}

/// The usage line of the errors.
const usage = "gleam test -- --only \"Suite/group/test\""

/// The maximum number of closest paths that the error of an unknown path shows.
const closest_count = 3

/// Render a selection error with the same usage or nearest matches as the command line.
///
/// ## Example
///
/// ### Preserve the cause of a selection error <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/errors/selection_error_to_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_errors.{Invalid}
/// import dream_test/errors.{selection_error_to_error}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/selection.{MissingArgument, format_selection_error}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("SelectionError", [
///     it("preserves MissingArgument as the cause", fn() {
///       // Arrange
///       let cause = MissingArgument
///       // Act
///       let mapped = selection_error_to_error(cause)
///       // Assert
///       mapped
///       |> should
///       |> match_equal(Invalid(format_selection_error(cause), cause))
///       |> require_match(
///         "expected Invalid with the original MissingArgument cause",
///       )
///     }),
///   ])
/// }
/// ```
pub fn format_selection_error(error: SelectionError) -> String {
  case error {
    MissingArgument ->
      build_missing_path_error("The command line ends after --only.")
    EmptyPath -> build_missing_path_error("The path after --only is empty.")
    InvalidEscape(text) -> format_error(text)
    UnknownPaths(paths, tests) ->
      concat(map(paths, build_unknown_path_error(_, tests)))
  }
}

/// The `--only` paths in `arguments`, in their order. Other arguments
/// are not for the runner, so this ignores them.
///
/// ## Example
///
/// ### Parse arguments for a shopping suite <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/selection/parse_arguments.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/selection.{OnlyPath, parse_arguments}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("parse_arguments", [
///     it("ignores options from the host", fn() {
///       // Act
///       let actual = parse_arguments(["--verbose", "--only", "Shop/add"])
///       // Assert
///       actual
///       |> should
///       |> match_equal(Ok([OnlyPath("Shop/add", ["Shop", "add"])]))
///       |> require_match("ignores options from the host")
///     }),
///   ])
/// }
/// ```
pub fn parse_arguments(
  arguments: List(String),
) -> Result(List(OnlyPath), SelectionError) {
  parse_arguments_loop(arguments, [])
}

/// The path of the names: each name with `\` and `/` escaped, joined
/// with `/`.
///
/// ## Example
///
/// ### Format path for a shopping suite <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/selection/format_path.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/selection.{format_path}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("format_path", [
///     it("escapes a slash in a name", fn() {
///       // Act
///       let actual = format_path(["Shop", "a/b"])
///       // Assert
///       actual
///       |> should
///       |> match_equal("Shop/a\\/b")
///       |> require_match("escapes a slash in a name")
///     }),
///   ])
/// }
/// ```
pub fn format_path(names: List(String)) -> String {
  names
  |> map(format_name)
  |> join("/")
}

/// The command that runs only the test, group or suite with these names.
///
/// ## Example
///
/// ### Format command for a shopping suite <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/selection/format_command.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/selection.{format_command}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("format_command", [
///     it("quotes the selected path", fn() {
///       // Act
///       let actual = format_command(["Shop", "add item"])
///       // Assert
///       actual
///       |> should
///       |> match_equal("gleam test -- --only \"Shop/add item\"")
///       |> require_match("quotes the selected path")
///     }),
///   ])
/// }
/// ```
pub fn format_command(names: List(String)) -> String {
  "gleam test -- --only " <> format_shell_argument(format_path(names))
}

/// `text` as one word of a POSIX shell. Text with no `"`, `$`, `` ` ``,
/// `\` or `!` goes in double quotes. Other text goes in single quotes,
/// and each `'` in it becomes `'\''`.
///
/// ## Example
///
/// ### Format shell argument for a shopping suite <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/selection/format_shell_argument.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/selection.{format_shell_argument}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("format_shell_argument", [
///     it("prevents shell expansion", fn() {
///       // Act
///       let actual = format_shell_argument("$HOME")
///       // Assert
///       actual
///       |> should
///       |> match_equal("'$HOME'")
///       |> require_match("prevents shell expansion")
///     }),
///   ])
/// }
/// ```
pub fn format_shell_argument(text: String) -> String {
  case any(to_graphemes(text), is_special_in_double_quotes) {
    True -> "'" <> string.replace(text, "'", "'\\''") <> "'"
    False -> "\"" <> text <> "\""
  }
}

/// Whether one of the paths selects the test with these names: the path
/// is the names of the test, or of a group or suite around it.
///
/// ## Example
///
/// ### Is selected for a shopping suite <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/selection/is_selected.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/selection.{OnlyPath, is_selected}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("is_selected", [
///     it("selects children of a group", fn() {
///       // Act
///       let actual =
///         is_selected([OnlyPath("Shop", ["Shop"])], ["Shop", "add item"])
///       // Assert
///       actual
///       |> should
///       |> match_equal(True)
///       |> require_match("selects children of a group")
///     }),
///   ])
/// }
/// ```
pub fn is_selected(paths: List(OnlyPath), names: List(String)) -> Bool {
  case paths {
    [] -> False
    [only_path, ..rest] ->
      is_selected_path(only_path, names) || is_selected(rest, names)
  }
}

/// The `--only` paths in `arguments`, when each one selects at least one
/// of the tests, else a selection error. `tests` holds the names of each
/// test, before any filter.
///
/// ## Example
///
/// ### Validate paths for a shopping suite <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/selection/validate_paths.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/selection.{MissingArgument, validate_paths}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("validate_paths", [
///     it("checks selection before running", fn() {
///       // Act
///       let actual = validate_paths(["--only"], [["Shop", "add"]])
///       // Assert
///       actual
///       |> should
///       |> match_equal(Error(MissingArgument))
///       |> require_match("checks selection before running")
///     }),
///   ])
/// }
/// ```
pub fn validate_paths(
  arguments: List(String),
  tests: List(List(String)),
) -> Result(List(OnlyPath), SelectionError) {
  case parse_arguments(arguments) {
    Ok(paths) -> result.replace(validate_selected_paths(paths, tests), paths)
    Error(text) -> Error(text)
  }
}

/// `Ok(Nil)` when each path selects at least one of the tests, else the
/// list of paths that selects no test. `tests` holds the
/// names of each test, before any filter.
///
/// ## Example
///
/// ### Validate selected paths for a shopping suite <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/selection/validate_selected_paths.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/selection.{OnlyPath, validate_selected_paths}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("validate_selected_paths", [
///     it("accepts a group with matching tests", fn() {
///       // Act
///       let actual =
///         validate_selected_paths([OnlyPath("Shop", ["Shop"])], [["Shop", "add"]])
///       // Assert
///       actual
///       |> should
///       |> match_equal(Ok(Nil))
///       |> require_match("accepts a group with matching tests")
///     }),
///   ])
/// }
/// ```
pub fn validate_selected_paths(
  paths: List(OnlyPath),
  tests: List(List(String)),
) -> Result(Nil, SelectionError) {
  case get_unknown_path_errors(paths, tests, []) {
    [] -> Ok(Nil)
    paths -> Error(UnknownPaths(paths, tests))
  }
}

/// The names in the path `text`, or the selection error.
fn parse_path(text: String) -> Result(List(String), SelectionError) {
  case text {
    "" -> Error(EmptyPath)
    _ -> parse_names(text, to_graphemes(text), "", [])
  }
}

fn parse_arguments_loop(
  arguments: List(String),
  paths_rev: List(OnlyPath),
) -> Result(List(OnlyPath), SelectionError) {
  case arguments {
    [] -> Ok(reverse(paths_rev))
    ["--only"] -> Error(MissingArgument)
    ["--only", text, ..rest] ->
      add_parsed_path(text, parse_path(text), rest, paths_rev)
    [_other, ..rest] -> parse_arguments_loop(rest, paths_rev)
  }
}

fn add_parsed_path(
  text: String,
  parsed: Result(List(String), SelectionError),
  rest: List(String),
  paths_rev: List(OnlyPath),
) -> Result(List(OnlyPath), SelectionError) {
  case parsed {
    Ok(names) ->
      parse_arguments_loop(rest, [
        OnlyPath(text: text, names: names),
        ..paths_rev
      ])
    Error(error) -> Error(error)
  }
}

/// The original spelling and the unescaped suite, group and test names.
fn parse_names(
  text: String,
  characters: List(String),
  name: String,
  names_rev: List(String),
) -> Result(List(String), SelectionError) {
  case characters {
    [] -> Ok(reverse([name, ..names_rev]))
    ["\\", "/", ..rest] -> parse_names(text, rest, name <> "/", names_rev)
    ["\\", "\\", ..rest] -> parse_names(text, rest, name <> "\\", names_rev)
    ["\\", ..] -> Error(InvalidEscape(text))
    ["/", ..rest] -> parse_names(text, rest, "", [name, ..names_rev])
    [character, ..rest] -> parse_names(text, rest, name <> character, names_rev)
  }
}

fn build_missing_path_error(reason: String) -> String {
  "\n--only needs a path\n"
  <> "  "
  <> reason
  <> "\n"
  <> "  Fix: put the path of a test, a group or a suite after --only, for example: "
  <> usage
  <> "\n\n"
}

fn format_error(text: String) -> String {
  "\n--only path is not correct: "
  <> format_shell_argument(text)
  <> "\n"
  <> "  Reason: a \\ in a path must come before a / or a \\.\n"
  <> "  Fix: write a / in a name as \\/, and a \\ in a name as \\\\.\n\n"
}

fn format_name(name: String) -> String {
  name
  |> string.replace("\\", "\\\\")
  |> string.replace("/", "\\/")
}

fn is_special_in_double_quotes(character: String) -> Bool {
  contains(["\"", "$", "`", "\\", "!"], character)
}

/// Whether the path is the names of the test, or of a group or suite
/// around it.
fn is_selected_path(only_path: OnlyPath, names: List(String)) -> Bool {
  take(names, length(only_path.names)) == only_path.names
}

fn get_unknown_path_errors(
  paths: List(OnlyPath),
  tests: List(List(String)),
  errors_rev: List(OnlyPath),
) -> List(OnlyPath) {
  case paths {
    [] -> reverse(errors_rev)
    [only_path, ..rest] ->
      get_unknown_path_errors(
        rest,
        tests,
        add_unknown_path_error(only_path, tests, errors_rev),
      )
  }
}

fn add_unknown_path_error(
  only_path: OnlyPath,
  tests: List(List(String)),
  errors_rev: List(OnlyPath),
) -> List(OnlyPath) {
  case has_selected_test(only_path, tests) {
    True -> errors_rev
    False -> [only_path, ..errors_rev]
  }
}

fn has_selected_test(only_path: OnlyPath, tests: List(List(String))) -> Bool {
  case tests {
    [] -> False
    [names, ..rest] ->
      is_selected_path(only_path, names) || has_selected_test(only_path, rest)
  }
}

fn build_unknown_path_error(
  only_path: OnlyPath,
  tests: List(List(String)),
) -> String {
  "\nNo test has the --only path "
  <> format_shell_argument(only_path.text)
  <> "\n"
  <> get_closest_lines(get_closest_paths(only_path.text, tests))
  <> "  Fix: use the full path: the suite name, the group names and the test name, joined with /. Write a / in a name as \\/.\n\n"
}

fn get_closest_lines(closest: List(List(String))) -> String {
  case closest {
    [] -> "  The run has no tests.\n"
    _ -> "  Closest paths:\n" <> concat(map(closest, format_closest_line))
  }
}

fn format_closest_line(names: List(String)) -> String {
  "    " <> format_command(names) <> "\n"
}

/// The paths of the tests, groups and suites nearest to `text`, nearest
/// first. Paths at the same distance keep the order of the run.
fn get_closest_paths(
  text: String,
  tests: List(List(String)),
) -> List(List(String)) {
  let candidates =
    tests
    |> flat_map(get_name_prefixes)
    |> unique
  set_distances(text, candidates, [])
  |> sort(by_distance)
  |> take(closest_count)
  |> map(get_names_of_pair)
}

/// The names of each suite and group around a test, then the test.
fn get_name_prefixes(names: List(String)) -> List(List(String)) {
  get_name_prefixes_loop(names, [], [])
}

fn get_name_prefixes_loop(
  names: List(String),
  prefix_rev: List(String),
  prefixes_rev: List(List(String)),
) -> List(List(String)) {
  case names {
    [] -> reverse(prefixes_rev)
    [name, ..rest] -> {
      let next_prefix_rev = [name, ..prefix_rev]
      get_name_prefixes_loop(rest, next_prefix_rev, [
        reverse(next_prefix_rev),
        ..prefixes_rev
      ])
    }
  }
}

/// Each path with its distance to `text`.
fn set_distances(
  text: String,
  candidates: List(List(String)),
  pairs_rev: List(#(Int, List(String))),
) -> List(#(Int, List(String))) {
  case candidates {
    [] -> reverse(pairs_rev)
    [names, ..rest] ->
      set_distances(text, rest, [
        #(distance(text, format_path(names)), names),
        ..pairs_rev
      ])
  }
}

fn by_distance(
  first: #(Int, List(String)),
  second: #(Int, List(String)),
) -> Order {
  compare(first.0, second.0)
}

fn get_names_of_pair(pair: #(Int, List(String))) -> List(String) {
  pair.1
}

/// The edit distance (Levenshtein) between two texts, in graphemes.
fn distance(first: String, second: String) -> Int {
  let second_characters = to_graphemes(second)
  let first_row = numbers_down_to_zero(length(second_characters), [])
  format_distance_rows(to_graphemes(first), second_characters, first_row, 1)
}

fn format_distance_rows(
  first_characters: List(String),
  second_characters: List(String),
  row: List(Int),
  row_number: Int,
) -> Int {
  case first_characters {
    [] -> format_last_of_row(row)
    [character, ..rest] ->
      format_distance_rows(
        rest,
        second_characters,
        format_next_row(row, second_characters, character, row_number, [
          row_number,
        ]),
        row_number + 1,
      )
  }
}

/// The next row of the distance table, from the row above it.
fn format_next_row(
  above: List(Int),
  second_characters: List(String),
  character: String,
  left: Int,
  row_rev: List(Int),
) -> List(Int) {
  case above, second_characters {
    [diagonal, up, ..above_rest], [second_character, ..second_rest] -> {
      let value =
        min(
          min(up + 1, left + 1),
          diagonal + get_change_cost(character, second_character),
        )
      format_next_row([up, ..above_rest], second_rest, character, value, [
        value,
        ..row_rev
      ])
    }
    _, _ -> reverse(row_rev)
  }
}

/// The numbers from 0 to `number`, in order.
fn numbers_down_to_zero(number: Int, numbers: List(Int)) -> List(Int) {
  case number < 0 {
    True -> numbers
    False -> numbers_down_to_zero(number - 1, [number, ..numbers])
  }
}

fn get_change_cost(first: String, second: String) -> Int {
  case first == second {
    True -> 0
    False -> 1
  }
}

/// The last number of a row. A row is never empty.
fn format_last_of_row(row: List(Int)) -> Int {
  fold(row, 0, get_keep_second)
}

fn get_keep_second(_first: Int, second: Int) -> Int {
  second
}

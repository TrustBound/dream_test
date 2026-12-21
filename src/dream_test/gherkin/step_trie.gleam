//// Fast step-definition lookup using Cucumber-Expression-style placeholders.
////
//// This is the data structure behind `dream_test/gherkin/steps`. It finds
//// the step definition for a line of step text.
////
//// ## Words
////
//// Step text and step patterns are split into words by one function,
//// `split_step_text`. A space ends a word. A double-quoted run, such as
//// `"Red Widget"`, stays in one word with its spaces. A quoted run starts
//// at a double quote at the start of a word, also after `(` or `[`. It
//// ends at a double quote before a space, the end of the text, or closing
//// punctuation (`,` `.` `)` `]` `;` `:` `!` `?`). So the quote in `O"Brien`
//// or `5"` is an ordinary character, and `"apple", "banana"` is two words. Because both sides use
//// the same split, a pattern without placeholders always matches its own
//// text.
////
//// ## Placeholder syntax
////
//// - `{int}`: an integer, such as `42` or `-5`
//// - `{float}`: a number as Cucumber reads it: an optional sign, digits
////   with an optional `.` and digits (or `.` and digits alone), and an
////   optional exponent, such as `3.14`, `-0.5`, `20`, `.5` or `1.5e-3`.
////   `5.`, `1,000` and `NaN` are not numbers
//// - `{string}`: a double-quoted string, such as `"hello world"`. The
////   capture does not include the quotes.
//// - `{word}`: a run of characters with no space, such as `alice` or `user42`
//// - `{}`: any text in one word
////
//// A placeholder can have literal text before or after it in the same word.
//// For example, `${float}USD` matches `$19.99USD` and captures `19.99` as a
//// float. A space in a pattern must be a space in the text: `$ {float}` does
//// not match `$19.99`.
////
//// ## Priority
////
//// When more than one pattern matches a step, lookup compares the words from
//// left to right and takes the pattern with the more specific word at the
//// first word where they differ:
////
//// 1. A word with no placeholders comes first.
//// 2. Then a word with more segments (literal text and placeholders) comes
////    first. `{int}%` comes before `{word}`.
//// 3. Then the segments are compared from left to right. Literal text comes
////    before `{string}`, then `{int}`, `{float}`, `{word}` and `{}`. Longer
////    literal text comes before shorter literal text.
////
//// If the most specific word leads to no match for the rest of the step,
//// lookup tries the next word in this order. So lookup finds a match whenever
//// one exists.
////
//// ## Example
////
//// ### Look up a step with a float capture <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/step_trie/lookup.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/gherkin/step_trie.{
////   CapturedFloat, StepMatch, format_definition_error, insert, lookup, new,
//// }
//// import dream_test/gherkin/types.{ThenPhase}
//// import dream_test/matchers.{match_equal, require_match, should}
//// import dream_test/types.{type AssertionResult} as _
//// import gleam/option.{Some}
//// import gleam/result.{map_error, try}
////
//// pub fn total_usd_captures_a_float() -> Result(AssertionResult, String) {
////   use trie <- try(
////     new()
////     |> insert(
////       phase: ThenPhase,
////       pattern: "the total is ${float}USD",
////       handler: "total_usd",
////     )
////     |> map_error(format_definition_error),
////   )
////
////   lookup(trie, ThenPhase, "the total is $19.99USD")
////   |> should
////   |> match_equal(
////     Some(
////       StepMatch(handler: "total_usd", captures: [
////         CapturedFloat(19.99),
////       ]),
////     ),
////   )
////   |> require_match("expected float capture for $19.99USD")
//// }
//// ```

import dream_test/gherkin/types.{type StepPhase, phase_to_string}
import gleam/dict.{type Dict, get, has_key}
import gleam/float
import gleam/int
import gleam/list.{key_find, key_set, reverse, sort}
import gleam/option.{type Option, None, Some}
import gleam/order.{type Order, Eq, break_tie}
import gleam/result.{try}
import gleam/string.{
  drop_start, first, pop_grapheme, slice, split_once, starts_with,
}

// ============================================================================
// Segment Types
// ============================================================================

/// A value captured from step text during matching.
///
/// Each captured placeholder produces a typed value.
///
pub type CapturedValue {
  /// Integer value from {int}
  CapturedInt(Int)
  /// Float value from {float}
  CapturedFloat(Float)
  /// String value from {string} (without quotes)
  CapturedString(String)
  /// Word value from {word} or {}
  CapturedWord(String)
}

/// Result of a successful step match.
///
/// Contains the matched handler and captured values.
///
pub type StepMatch(handler) {
  /// The chosen handler and captures in pattern order.
  StepMatch(
    /// The handler that matched
    handler: handler,
    /// Captured values in order of appearance
    captures: List(CapturedValue),
  )
}

/// One segment of a word in a step pattern.
///
/// `parse_step_pattern` splits each word of a pattern into segments. A word
/// without placeholders is one `LiteralText` segment. The word `${float}USD`
/// is `[LiteralText("$"), FloatParam, LiteralText("USD")]`.
///
pub type StepSegment {
  /// Literal text that the step text must contain exactly.
  /// Example: "have" in "I have {int} items"
  LiteralText(String)

  /// Integer parameter capture.
  /// Matches: 42, -5, 0
  IntParam

  /// Float parameter capture.
  /// Matches: 3.14, -0.5, 2.0
  FloatParam

  /// Double-quoted string parameter capture.
  /// Matches: "hello world", "test"
  StringParam

  /// Word parameter capture.
  /// Matches a run of characters with no space
  WordParam

  /// Anonymous capture.
  /// Matches any text in one word
  AnyParam
}

// ============================================================================
// Captured Values
// ============================================================================

// ============================================================================
// Trie Node
// ============================================================================

/// A node in the step trie.
///
/// Each node can store handlers for different phases. It has one child for
/// each literal word and one child for each word with placeholders.
///
pub opaque type StepTrieNode(handler) {
  StepTrieNode(
    /// Handlers at this node, keyed by phase (one handler for each phase)
    handlers: Dict(StepPhase, handler),
    /// Child nodes for words without placeholders, keyed by the word
    literal_children: Dict(String, StepTrieNode(handler)),
    /// Child nodes for words with placeholders, in priority order
    pattern_children: List(#(List(StepSegment), StepTrieNode(handler))),
  )
}

// ============================================================================
// Step Trie
// ============================================================================

/// Trie for fast step lookup.
///
/// The trie is the main data structure holding all step definitions.
/// Patterns are organized by word, so lookup follows the words of the step
/// text.
///
pub opaque type StepTrie(handler) {
  StepTrie(root: StepTrieNode(handler))
}

/// Whether the word so far is empty or holds only `(` and `[`. The
/// tokenizer keeps this as it reads, so it never reads the word again.
type WordStart {
  AtWordStart
  PastWordStart
}

/// The state of a lookup at one word of the step text.
type WordLookup {
  WordLookup(
    phase: StepPhase,
    word: String,
    rest: List(String),
    captures: List(CapturedValue),
  )
}

/// A placeholder at the start of `text`, followed by the `rest` segments.
type PlaceholderMatch {
  PlaceholderMatch(
    capture: fn(String) -> Result(CapturedValue, Nil),
    rest: List(StepSegment),
    text: String,
    captures: List(CapturedValue),
  )
}

/// The part after the digits of a number: no `.`, or a `.` and its digits.
type Fraction {
  NoFraction
  Fraction(digits: String)
}

/// A conflicting registration retains the phase and the original pattern.
pub type DefinitionError {
  /// Another definition already matches the same pattern in this phase.
  DuplicateDefinition(phase: StepPhase, pattern: String)
}

// ============================================================================
// Trie Construction
// ============================================================================

/// Create a new empty step trie.
///
/// Returns a trie with no step definitions.
///
/// ## Example
///
/// ### Insert a pattern into a new trie <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/step_trie/new.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/step_trie.{
///   type DefinitionError, type StepTrie, insert, new,
/// }
/// import dream_test/gherkin/types.{GivenPhase}
///
/// pub fn empty_cart_trie() -> Result(StepTrie(String), DefinitionError) {
///   new()
///   |> insert(
///     phase: GivenPhase,
///     pattern: "I have an empty cart",
///     handler: "empty",
///   )
/// }
/// ```
///
pub fn new() -> StepTrie(handler) {
  StepTrie(root: empty_node())
}

/// Insert a step pattern into the trie.
///
/// Adds a handler for one phase at the path specified by the pattern. Each
/// pattern can have one handler for each phase. The same pattern in a
/// different phase is a different step definition.
///
/// ## Parameters
///
/// - `trie`: The trie to insert into
/// - `phase`: The phase of the step definition (`GivenPhase`, `WhenPhase` or
///   `ThenPhase`)
/// - `pattern`: Step pattern with placeholders (e.g., "I have {int} items")
/// - `handler`: The handler to store
///
/// ## Returns
///
/// - `Ok(StepTrie)`: The trie with the new step definition
/// - `Error(DuplicateDefinition(phase, pattern))` for a handler with a
///   pattern with the same segments. The error names the phase and the
///   pattern.
///
/// ## Example
///
/// ### Insert a pattern with a placeholder <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/step_trie/insert.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/step_trie.{
///   type DefinitionError, type StepTrie, insert, new,
/// }
/// import dream_test/gherkin/types.{GivenPhase}
///
/// pub fn item_count_trie() -> Result(StepTrie(String), DefinitionError) {
///   new()
///   |> insert(phase: GivenPhase, pattern: "I have {int} items", handler: "count")
/// }
/// ```
///
pub fn insert(
  trie trie: StepTrie(handler),
  phase phase: StepPhase,
  pattern pattern: String,
  handler handler: handler,
) -> Result(StepTrie(handler), DefinitionError) {
  let words = parse_step_pattern(pattern)
  case add_to_node(trie.root, phase, words, handler) {
    Ok(updated_root) -> Ok(StepTrie(root: updated_root))
    Error(Nil) -> Error(DuplicateDefinition(phase, pattern))
  }
}

// ============================================================================
// Pattern Parsing
// ============================================================================

/// Parse a step pattern string into words of segments.
///
/// Splits the pattern into words with `split_step_text`, the same function
/// that splits step text. Then it splits each word into segments.
/// Placeholders like `{int}` become typed parameter segments. The text around
/// them becomes `LiteralText` segments.
///
/// ## Placeholder Syntax
///
/// | Placeholder | Segment Type | Matches |
/// |-------------|--------------|---------|
/// | `{int}` | `IntParam` | Integers like `42`, `-5` |
/// | `{float}` | `FloatParam` | Numbers like `3.14`, `20`, `.5`, `1e5` |
/// | `{string}` | `StringParam` | Double-quoted strings like `"hello"` |
/// | `{word}` | `WordParam` | A run of characters with no space |
/// | `{}` | `AnyParam` | Any text in one word |
///
/// Other text in braces, such as `{name}`, is literal text.
///
/// ## Prefix and Suffix Handling
///
/// A placeholder can have literal text before or after it in the same word:
///
/// - `${float}` → `[LiteralText("$"), FloatParam]`
/// - `{int}%` → `[IntParam, LiteralText("%")]`
/// - `${float}USD` → `[LiteralText("$"), FloatParam, LiteralText("USD")]`
///
/// This enables patterns like `"the price is ${float}"` to match text like
/// `"the price is $19.99"` and capture `19.99` as the float value.
///
/// ## Example
///
/// ### Split a pattern into segments <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/step_trie/parse_step_pattern.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/step_trie.{FloatParam, LiteralText, parse_step_pattern}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn float_with_prefix_and_suffix_splits_into_segments() -> Result(
///   AssertionResult,
///   String,
/// ) {
///   parse_step_pattern("the total is ${float}USD")
///   |> should
///   |> match_equal([
///     [LiteralText("the")],
///     [LiteralText("total")],
///     [LiteralText("is")],
///     [
///       LiteralText("$"),
///       FloatParam,
///       LiteralText("USD"),
///     ],
///   ])
///   |> require_match(
///     "expected ${float}USD to split into literal + FloatParam segments",
///   )
/// }
/// ```
///
pub fn parse_step_pattern(pattern pattern: String) -> List(List(StepSegment)) {
  pattern
  |> split_step_text
  |> list.map(parse_pattern_word)
}

// ============================================================================
// Trie Lookup
// ============================================================================

/// Look up a step in the trie.
///
/// Searches for a handler of the given phase that matches the step text.
/// Only handlers of that phase match. If more than one pattern matches,
/// lookup takes the one with the highest priority (see the module
/// documentation).
///
/// Lookup follows the words of the step text through the trie. It goes back
/// and tries another branch only when a branch does not match.
///
/// ## Parameters
///
/// - `trie`: The trie to search
/// - `phase`: The phase of the step (`GivenPhase`, `WhenPhase` or `ThenPhase`)
/// - `text`: Step text to match (e.g., "I have 42 items")
///
/// ## Returns
///
/// - `Some(StepMatch)`: Contains matched handler and captured values
/// - `None`: No step definition matched
///
/// ## Example
///
/// ### Look up a step with a float capture <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/step_trie/lookup.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/step_trie.{
///   CapturedFloat, StepMatch, format_definition_error, insert, lookup, new,
/// }
/// import dream_test/gherkin/types.{ThenPhase}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
/// import gleam/option.{Some}
/// import gleam/result.{map_error, try}
///
/// pub fn total_usd_captures_a_float() -> Result(AssertionResult, String) {
///   use trie <- try(
///     new()
///     |> insert(
///       phase: ThenPhase,
///       pattern: "the total is ${float}USD",
///       handler: "total_usd",
///     )
///     |> map_error(format_definition_error),
///   )
///
///   lookup(trie, ThenPhase, "the total is $19.99USD")
///   |> should
///   |> match_equal(
///     Some(
///       StepMatch(handler: "total_usd", captures: [
///         CapturedFloat(19.99),
///       ]),
///     ),
///   )
///   |> require_match("expected float capture for $19.99USD")
/// }
/// ```
///
pub fn lookup(
  trie trie: StepTrie(handler),
  phase phase: StepPhase,
  text text: String,
) -> Option(StepMatch(handler)) {
  let words = split_step_text(text)
  find_in_node(trie.root, phase, words, [])
}

/// Split step text, or a step pattern, into words.
///
/// `lookup` uses this function for step text and `parse_step_pattern` uses it
/// for patterns, so both are split in the same way.
///
/// ## Rules
///
/// 1. A space ends a word. Two or more spaces do not make an empty word.
/// 2. A double-quoted run, such as `"Red Widget"`, stays in one word with its
///    spaces and quotes.
/// 3. A quoted run starts at a double quote at the start of a word, also
///    after `(` or `[`. It ends at a double quote before a space, before
///    the end of the text, or before one of `,` `.` `)` `]` `;` `:` `!`
///    `?`. So `I add "apple", "banana"` gives the words `"apple",` and
///    `"banana"`, and `call ("hello world")` gives `("hello world")`.
/// 4. Any other double quote is an ordinary character: in
///    `the input 5" is valid` and `O"Brien says "hi"`, the words are
///    `5"` and `O"Brien`.
///
/// ## Example
///
/// ### Split step text into words <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/step_trie/tokenize_step_text.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/step_trie.{split_step_text}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn quoted_run_stays_one_word() -> Result(AssertionResult, String) {
///   split_step_text("I add \"Red Widget\" and pay $19.99USD")
///   |> should
///   |> match_equal(["I", "add", "\"Red Widget\"", "and", "pay", "$19.99USD"])
///   |> require_match("expected tokenization to keep the quoted run")
/// }
/// ```
///
pub fn split_step_text(text text: String) -> List(String) {
  split_preserving_quotes(text, [], "", AtWordStart, False)
}

/// Write a registration error for a feature report.
///
/// ## Example
///
/// ### Preserve the cause of a definition error <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/errors/definition_error_to_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_errors.{Conflict}
/// import dream_test/errors.{definition_error_to_error}
/// import dream_test/gherkin/step_trie.{
///   DuplicateDefinition, format_definition_error,
/// }
/// import dream_test/gherkin/types.{GivenPhase}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("DefinitionError", [
///     it("preserves DuplicateDefinition as the cause", fn() {
///       // Arrange
///       let cause = DuplicateDefinition(GivenPhase, "a shop")
///       // Act
///       let mapped = definition_error_to_error(cause)
///       // Assert
///       mapped
///       |> should
///       |> match_equal(Conflict(format_definition_error(cause), cause))
///       |> require_match(
///         "expected Conflict with the original DuplicateDefinition cause",
///       )
///     }),
///   ])
/// }
/// ```
pub fn format_definition_error(error: DefinitionError) -> String {
  format_duplicate_definition_message(error.phase, error.pattern)
}

/// Create an empty trie node.
fn empty_node() -> StepTrieNode(handler) {
  StepTrieNode(
    handlers: dict.new(),
    literal_children: dict.new(),
    pattern_children: [],
  )
}

fn format_duplicate_definition_message(
  phase: StepPhase,
  pattern: String,
) -> String {
  "Duplicate step definition: "
  <> phase_to_string(phase)
  <> " \""
  <> pattern
  <> "\" is already defined. Each pattern can have one definition for each of Given, When and Then."
}

fn add_to_node(
  node: StepTrieNode(handler),
  phase: StepPhase,
  words: List(List(StepSegment)),
  handler: handler,
) -> Result(StepTrieNode(handler), Nil) {
  case words {
    [] -> add_handler_at_node(node, phase, handler)
    [[LiteralText(word)], ..rest] ->
      add_literal_word(node, word, phase, rest, handler)
    [segments, ..rest] -> add_pattern_word(node, segments, phase, rest, handler)
  }
}

/// A node holds one handler for each phase. A second handler for the same
/// phase is a duplicate step definition.
fn add_handler_at_node(
  node: StepTrieNode(handler),
  phase: StepPhase,
  handler: handler,
) -> Result(StepTrieNode(handler), Nil) {
  case has_key(node.handlers, phase) {
    True -> Error(Nil)
    False ->
      Ok(
        StepTrieNode(
          ..node,
          handlers: dict.insert(node.handlers, phase, handler),
        ),
      )
  }
}

fn add_literal_word(
  node: StepTrieNode(handler),
  word: String,
  phase: StepPhase,
  rest: List(List(StepSegment)),
  handler: handler,
) -> Result(StepTrieNode(handler), Nil) {
  let child = get_existing_or_empty(get(node.literal_children, word))
  case add_to_node(child, phase, rest, handler) {
    Ok(updated_child) ->
      Ok(
        StepTrieNode(
          ..node,
          literal_children: dict.insert(
            node.literal_children,
            word,
            updated_child,
          ),
        ),
      )
    Error(Nil) -> Error(Nil)
  }
}

fn add_pattern_word(
  node: StepTrieNode(handler),
  segments: List(StepSegment),
  phase: StepPhase,
  rest: List(List(StepSegment)),
  handler: handler,
) -> Result(StepTrieNode(handler), Nil) {
  let child = get_existing_or_empty(key_find(node.pattern_children, segments))
  case add_to_node(child, phase, rest, handler) {
    Ok(updated_child) ->
      Ok(
        StepTrieNode(
          ..node,
          pattern_children: node.pattern_children
            |> key_set(segments, updated_child)
            |> sort(compare_pattern_children),
        ),
      )
    Error(Nil) -> Error(Nil)
  }
}

fn get_existing_or_empty(
  found: Result(StepTrieNode(handler), Nil),
) -> StepTrieNode(handler) {
  case found {
    Ok(existing) -> existing
    Error(Nil) -> empty_node()
  }
}

/// Order two pattern children by priority. The child that lookup tries first
/// is `Lt`.
fn compare_pattern_children(
  left: #(List(StepSegment), StepTrieNode(handler)),
  right: #(List(StepSegment), StepTrieNode(handler)),
) -> Order {
  int.compare(list.length(right.0), list.length(left.0))
  |> break_tie(compare_segment_lists(left.0, right.0))
}

/// Compare two segment lists of the same length from left to right.
fn compare_segment_lists(
  left: List(StepSegment),
  right: List(StepSegment),
) -> Order {
  case left, right {
    [left_first, ..left_rest], [right_first, ..right_rest] ->
      compare_segments(left_first, right_first)
      |> break_tie(compare_segment_lists(left_rest, right_rest))
    _, _ -> Eq
  }
}

fn compare_segments(left: StepSegment, right: StepSegment) -> Order {
  let left_text = format_literal_text(left)
  let right_text = format_literal_text(right)
  int.compare(get_segment_rank(left), get_segment_rank(right))
  |> break_tie(int.compare(string.length(right_text), string.length(left_text)))
  |> break_tie(string.compare(left_text, right_text))
}

fn get_segment_rank(segment: StepSegment) -> Int {
  case segment {
    LiteralText(_) -> 0
    StringParam -> 1
    IntParam -> 2
    FloatParam -> 3
    WordParam -> 4
    AnyParam -> 5
  }
}

fn format_literal_text(segment: StepSegment) -> String {
  case segment {
    LiteralText(text) -> text
    _ -> ""
  }
}

fn parse_pattern_word(word: String) -> List(StepSegment) {
  parse_segments(word, "", [])
  |> reverse
}

/// Walk a pattern word. `literal` holds the literal text since the last
/// placeholder. `segments` holds the finished segments in reverse order.
fn parse_segments(
  remaining: String,
  literal: String,
  segments: List(StepSegment),
) -> List(StepSegment) {
  case split_once(remaining, "{") {
    Ok(#(before, after)) ->
      parse_placeholder(after, literal <> before, segments)
    Error(Nil) -> add_literal(segments, literal <> remaining)
  }
}

/// `after` is the text after a `{`.
fn parse_placeholder(
  after: String,
  literal: String,
  segments: List(StepSegment),
) -> List(StepSegment) {
  case after {
    "int}" <> rest ->
      parse_segments(rest, "", [IntParam, ..add_literal(segments, literal)])
    "float}" <> rest ->
      parse_segments(rest, "", [FloatParam, ..add_literal(segments, literal)])
    "string}" <> rest ->
      parse_segments(rest, "", [StringParam, ..add_literal(segments, literal)])
    "word}" <> rest ->
      parse_segments(rest, "", [WordParam, ..add_literal(segments, literal)])
    "}" <> rest ->
      parse_segments(rest, "", [AnyParam, ..add_literal(segments, literal)])
    _ -> parse_segments(after, literal <> "{", segments)
  }
}

fn add_literal(
  segments: List(StepSegment),
  literal: String,
) -> List(StepSegment) {
  case literal {
    "" -> segments
    _ -> [LiteralText(literal), ..segments]
  }
}

fn split_preserving_quotes(
  remaining: String,
  tokens: List(String),
  current: String,
  word_start: WordStart,
  in_quotes: Bool,
) -> List(String) {
  case pop_grapheme(remaining) {
    Error(Nil) -> build_tokens(tokens, current)
    Ok(#(char, rest)) ->
      handle_char(char, rest, tokens, current, word_start, in_quotes)
  }
}

/// A double quote starts a quoted run at the start of a word, or after
/// opening brackets at the start of a word. It ends the run when a space,
/// the end of the text, or closing punctuation comes next. Any other double
/// quote is an ordinary character of the word.
fn handle_char(
  char: String,
  rest: String,
  tokens: List(String),
  current: String,
  word_start: WordStart,
  in_quotes: Bool,
) -> List(String) {
  case char, in_quotes, word_start, get_quoted_run_ends_before(rest) {
    "\"", False, AtWordStart, _ ->
      split_preserving_quotes(
        rest,
        tokens,
        current <> char,
        PastWordStart,
        True,
      )
    "\"", True, _, True ->
      split_preserving_quotes(
        rest,
        tokens,
        current <> char,
        PastWordStart,
        False,
      )
    " ", False, _, _ ->
      split_preserving_quotes(
        rest,
        add_token_if_non_empty(tokens, current),
        "",
        AtWordStart,
        False,
      )
    _, _, _, _ ->
      split_preserving_quotes(
        rest,
        tokens,
        current <> char,
        get_word_start_after(word_start, char),
        in_quotes,
      )
  }
}

/// The word start after `char` joins the word: only `(` and `[` keep the
/// word at its start.
fn get_word_start_after(word_start: WordStart, char: String) -> WordStart {
  case word_start, char {
    AtWordStart, "(" | AtWordStart, "[" -> AtWordStart
    _, _ -> PastWordStart
  }
}

/// True when the text after a quote is empty, or starts with a space or
/// with punctuation that cannot start a word.
fn get_quoted_run_ends_before(rest: String) -> Bool {
  case first(rest) {
    Error(Nil) -> True
    Ok(next) ->
      list.contains([" ", ",", ".", ")", "]", ";", ":", "!", "?"], next)
  }
}

fn build_tokens(tokens: List(String), current: String) -> List(String) {
  add_token_if_non_empty(tokens, current)
  |> reverse
}

fn add_token_if_non_empty(tokens: List(String), token: String) -> List(String) {
  case token {
    "" -> tokens
    _ -> [token, ..tokens]
  }
}

fn find_in_node(
  node: StepTrieNode(handler),
  phase: StepPhase,
  words: List(String),
  captures: List(CapturedValue),
) -> Option(StepMatch(handler)) {
  case words {
    [] -> find_handler_at_node(node, phase, captures)
    [word, ..rest] -> find_word(node, phase, word, rest, captures)
  }
}

fn find_handler_at_node(
  node: StepTrieNode(handler),
  phase: StepPhase,
  captures: List(CapturedValue),
) -> Option(StepMatch(handler)) {
  case get(node.handlers, phase) {
    Ok(handler) -> Some(StepMatch(handler, reverse(captures)))
    Error(Nil) -> None
  }
}

/// Match one word: first the literal child, then the pattern children in
/// priority order.
fn find_word(
  node: StepTrieNode(handler),
  phase: StepPhase,
  word: String,
  rest: List(String),
  captures: List(CapturedValue),
) -> Option(StepMatch(handler)) {
  let search =
    WordLookup(phase: phase, word: word, rest: rest, captures: captures)
  case get(node.literal_children, word) {
    Ok(child) -> find_after_literal_word(child, node, search)
    Error(Nil) -> find_pattern_children(node.pattern_children, search)
  }
}

fn find_after_literal_word(
  child: StepTrieNode(handler),
  node: StepTrieNode(handler),
  search: WordLookup,
) -> Option(StepMatch(handler)) {
  case find_in_node(child, search.phase, search.rest, search.captures) {
    Some(found) -> Some(found)
    None -> find_pattern_children(node.pattern_children, search)
  }
}

fn find_pattern_children(
  children: List(#(List(StepSegment), StepTrieNode(handler))),
  search: WordLookup,
) -> Option(StepMatch(handler)) {
  case children {
    [] -> None
    [#(segments, child), ..others] ->
      find_pattern_child(segments, child, others, search)
  }
}

fn find_pattern_child(
  segments: List(StepSegment),
  child: StepTrieNode(handler),
  others: List(#(List(StepSegment), StepTrieNode(handler))),
  search: WordLookup,
) -> Option(StepMatch(handler)) {
  case match_segments(segments, search.word, search.captures) {
    Some(captures) -> find_after_pattern_word(child, captures, others, search)
    None -> find_pattern_children(others, search)
  }
}

fn find_after_pattern_word(
  child: StepTrieNode(handler),
  captures: List(CapturedValue),
  others: List(#(List(StepSegment), StepTrieNode(handler))),
  search: WordLookup,
) -> Option(StepMatch(handler)) {
  case find_in_node(child, search.phase, search.rest, captures) {
    Some(found) -> Some(found)
    None -> find_pattern_children(others, search)
  }
}

// ============================================================================
// Word Matching
// ============================================================================

/// Match the segments of one pattern word against one word of step text.
/// Returns the captures with the new values in front.
fn match_segments(
  segments: List(StepSegment),
  text: String,
  captures: List(CapturedValue),
) -> Option(List(CapturedValue)) {
  case segments {
    [] -> match_end(text, captures)
    [LiteralText(literal), ..rest] ->
      match_literal(literal, rest, text, captures)
    [IntParam, ..rest] ->
      match_placeholder(
        PlaceholderMatch(parse_int, rest, text, captures),
        string.length(text),
      )
    [FloatParam, ..rest] ->
      match_placeholder(
        PlaceholderMatch(parse_float, rest, text, captures),
        string.length(text),
      )
    [StringParam, ..rest] ->
      match_placeholder(
        PlaceholderMatch(parse_string, rest, text, captures),
        string.length(text),
      )
    [WordParam, ..rest] ->
      match_placeholder(
        PlaceholderMatch(parse_word, rest, text, captures),
        string.length(text),
      )
    [AnyParam, ..rest] ->
      match_placeholder(
        PlaceholderMatch(parse_any, rest, text, captures),
        string.length(text),
      )
  }
}

fn match_end(
  text: String,
  captures: List(CapturedValue),
) -> Option(List(CapturedValue)) {
  case text {
    "" -> Some(captures)
    _ -> None
  }
}

fn match_literal(
  literal: String,
  rest: List(StepSegment),
  text: String,
  captures: List(CapturedValue),
) -> Option(List(CapturedValue)) {
  case starts_with(text, literal) {
    True ->
      match_segments(rest, drop_start(text, string.length(literal)), captures)
    False -> None
  }
}

/// Try the placeholder on the first `length` characters of the text, then on
/// fewer. The placeholder takes the longest text that lets the rest of the
/// word match.
fn match_placeholder(
  attempt: PlaceholderMatch,
  length: Int,
) -> Option(List(CapturedValue)) {
  case length {
    0 -> None
    _ -> match_placeholder_length(attempt, length)
  }
}

fn match_placeholder_length(
  attempt: PlaceholderMatch,
  length: Int,
) -> Option(List(CapturedValue)) {
  case attempt.capture(slice(attempt.text, 0, length)) {
    Ok(value) -> match_after_placeholder(attempt, length, value)
    Error(Nil) -> match_placeholder(attempt, length - 1)
  }
}

fn match_after_placeholder(
  attempt: PlaceholderMatch,
  length: Int,
  value: CapturedValue,
) -> Option(List(CapturedValue)) {
  let after = drop_start(attempt.text, length)
  case match_segments(attempt.rest, after, [value, ..attempt.captures]) {
    Some(captures) -> Some(captures)
    None -> match_placeholder(attempt, length - 1)
  }
}

fn parse_int(text: String) -> Result(CapturedValue, Nil) {
  case int.parse(text) {
    Ok(value) -> Ok(CapturedInt(value))
    Error(Nil) -> Error(Nil)
  }
}

/// A number as Cucumber reads `{float}`: an optional `+` or `-`, then
/// digits with an optional `.` and digits, or `.` and digits alone, then
/// an optional exponent: `e` or `E`, an optional `+` or `-`, and digits.
/// For example `20`, `.5`, `-3`, `1e5` and `1.5e-3`. Any other text, such
/// as `5.`, `1,000` or `NaN`, is not a float.
fn parse_float(text: String) -> Result(CapturedValue, Nil) {
  format_float_text(text)
  |> try(float.parse)
  |> result.map(CapturedFloat)
}

/// The text of a float in the form that `float.parse` reads:
/// `<sign><digits>.<digits>[e<sign><digits>]`.
fn format_float_text(text: String) -> Result(String, Nil) {
  let #(sign, unsigned) = parse_sign(text)
  let #(whole, after_whole) = parse_digits(unsigned, "")
  let #(fraction, after_fraction) = parse_fraction(after_whole)
  format_decimal(whole, fraction, sign, after_fraction)
}

fn parse_fraction(text: String) -> #(Fraction, String) {
  case text {
    "." <> after -> {
      let #(digits, rest) = parse_digits(after, "")
      #(Fraction(digits), rest)
    }
    _ -> #(NoFraction, text)
  }
}

/// `number`, with the exponent of `rest` when it has one. Any other text in
/// `rest` makes it not a number.
fn format_exponent_text(number: String, rest: String) -> Result(String, Nil) {
  case rest {
    "" -> Ok(number)
    "e" <> exponent | "E" <> exponent -> get_signed_exponent(number, exponent)
    _ -> Error(Nil)
  }
}

fn get_signed_exponent(
  number: String,
  exponent: String,
) -> Result(String, Nil) {
  let #(sign, unsigned) = parse_sign(exponent)
  parse_exponent_digits(unsigned, number, sign)
}

/// The `+` or `-` at the start of `text`, or `""`, and the rest.
fn parse_sign(text: String) -> #(String, String) {
  case text {
    "+" <> rest -> #("+", rest)
    "-" <> rest -> #("-", rest)
    _ -> #("", text)
  }
}

/// The ASCII digits at the start of `text`, after `digits`, and the rest.
fn parse_digits(text: String, digits: String) -> #(String, String) {
  case text {
    "0" as digit <> rest
    | "1" as digit <> rest
    | "2" as digit <> rest
    | "3" as digit <> rest
    | "4" as digit <> rest
    | "5" as digit <> rest
    | "6" as digit <> rest
    | "7" as digit <> rest
    | "8" as digit <> rest
    | "9" as digit <> rest -> parse_digits(rest, digits <> digit)
    _ -> #(digits, text)
  }
}

/// A double quote, any text without a double quote, and a double quote.
fn parse_string(text: String) -> Result(CapturedValue, Nil) {
  case text {
    "\"" <> rest -> parse_quoted_body(rest)
    _ -> Error(Nil)
  }
}

fn parse_word(text: String) -> Result(CapturedValue, Nil) {
  case string.contains(text, " ") {
    True -> Error(Nil)
    False -> Ok(CapturedWord(text))
  }
}

fn parse_any(text: String) -> Result(CapturedValue, Nil) {
  Ok(CapturedWord(text))
}

fn format_decimal(
  whole: String,
  fraction: Fraction,
  sign: String,
  after_fraction: String,
) -> Result(String, Nil) {
  case whole, fraction {
    "", NoFraction -> Error(Nil)
    _, NoFraction -> format_exponent_text(sign <> whole <> ".0", after_fraction)
    _, Fraction("") -> Error(Nil)
    "", Fraction(digits) ->
      format_exponent_text(sign <> "0." <> digits, after_fraction)
    _, Fraction(digits) ->
      format_exponent_text(sign <> whole <> "." <> digits, after_fraction)
  }
}

fn parse_exponent_digits(
  unsigned: String,
  number: String,
  sign: String,
) -> Result(String, Nil) {
  case parse_digits(unsigned, "") {
    #("", _) -> Error(Nil)
    #(digits, "") -> Ok(number <> "e" <> sign <> digits)
    #(_, _) -> Error(Nil)
  }
}

fn parse_quoted_body(rest: String) -> Result(CapturedValue, Nil) {
  case split_once(rest, "\"") {
    Ok(#(inner, "")) -> Ok(CapturedString(inner))
    Error(Nil) | Ok(_) -> Error(Nil)
  }
}

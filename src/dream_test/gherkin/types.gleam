//// Gherkin types for dream_test.
////
//// These are the data structures produced by the Gherkin parser and consumed
//// by the feature/discovery APIs. Most users won’t construct them directly,
//// but they’re useful when you’re integrating your own parser or tooling.
////
//// ## Example
////
//// Use this when building BDD suites (e.g. in a snippet `tests()` function).
////
//// ### Turn a step keyword into text <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/keyword_to_string.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/gherkin/types.{Given, keyword_to_string}
//// import dream_test/matchers.{match_equal, require_match, should}
//// import dream_test/types.{type AssertionResult} as _
////
//// pub fn given_reads_as_given() -> Result(AssertionResult, String) {
////   keyword_to_string(Given)
////   |> should
////   |> match_equal("Given")
////   |> require_match("expected Given")
//// }
//// ```

import gleam/option.{type Option, None, Some, to_result}

// ============================================================================
// Step Types
// ============================================================================

/// Keywords that can start a step.
///
/// In Gherkin, each step begins with one of these keywords:
/// - `Given` - Describes initial context/preconditions
/// - `When` - Describes an action
/// - `Then` - Describes an expected outcome
/// - `And` / `But` - Continues the previous step
/// - `Asterisk` - The `*` keyword, which also continues the previous step
///
/// When matching step definitions, `And`, `But` and `*` take the phase of the
/// step before them (e.g., `And` after `Given` is matched as a Given step).
/// See `StepPhase` and `find_phase`.
///
pub type StepKeyword {
  /// Set the starting state for a scenario.
  Given
  /// Perform the action under test.
  When
  /// Check the outcome of an action.
  Then
  /// Continue the phase of the preceding step.
  And
  /// Introduce a contrast in the preceding step's phase.
  But
  /// The `*` keyword. It takes the phase of the step before it.
  Asterisk
}

/// The phase of a step: the part of a scenario that the step belongs to.
///
/// Given, When and Then map to Arrange, Act and Assert. Every step definition
/// belongs to exactly one phase, and a step matches only the definitions of
/// its phase. `And`, `But` and `*` steps have no phase of their own: they take
/// the phase of the step before them (see `find_phase`).
///
/// ## Example
///
/// ### Resolve the phase of an And step <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/resolve_phase.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{And, GivenPhase, find_phase}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
/// import gleam/option.{Some}
///
/// pub fn and_after_given_is_a_given_step() -> Result(AssertionResult, String) {
///   find_phase(keyword: And, previous: Some(GivenPhase))
///   |> should
///   |> match_equal(Ok(GivenPhase))
///   |> require_match("expected And after Given to be a Given step")
/// }
/// ```
///
pub type StepPhase {
  /// Arrange: the context before the action (`Given` steps).
  GivenPhase
  /// Act: the action (`When` steps).
  WhenPhase
  /// Assert: the expected outcome (`Then` steps).
  ThenPhase
}

/// Multi-line text after a step, between two `"""` (or two `` ``` ``) lines.
///
/// - `content` - The text between the separators
/// - `content_type` - The media type after the opening separator, if any
///   (for example `json` in `"""json`)
///
/// ## Example
///
/// ### Build a DocString <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/doc_string.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{DocString}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
/// import gleam/option.{Some}
///
/// pub fn doc_string_holds_json() -> Result(AssertionResult, String) {
///   DocString(content: "{\"name\":\"example\"}", content_type: Some("json"))
///   |> should
///   |> match_equal(DocString(
///     content: "{\"name\":\"example\"}",
///     content_type: Some("json"),
///   ))
///   |> require_match("expected DocString to be constructible")
/// }
/// ```
///
pub type DocString {
  /// A multiline argument attached to a step.
  DocString(content: String, content_type: Option(String))
}

/// Table rows after a step, one `| cell | cell |` line for each row.
///
/// Each row is a list of cell values. The first row is usually the headers.
///
/// ## Example
///
/// ### Build a DataTable <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/data_table.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{DataTable}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
///
/// pub fn data_table_holds_rows() -> Result(AssertionResult, String) {
///   DataTable(rows: [["name", "email"], ["Alice", "alice@test.com"]])
///   |> should
///   |> match_equal(
///     DataTable(rows: [["name", "email"], ["Alice", "alice@test.com"]]),
///   )
///   |> require_match("expected DataTable to be constructible")
/// }
/// ```
///
pub type DataTable {
  /// Rows of cells attached to a step.
  DataTable(rows: List(List(String)))
}

/// A single step in a scenario.
///
/// Steps are the executable units of a scenario. Each step has:
/// - A keyword (Given/When/Then/And/But/*)
/// - Text describing the action
/// - An optional DocString
/// - An optional DataTable
/// - Its line in the feature text, when a parser read it
///
/// A step can have both a DocString and a DataTable, in either order, as
/// in the official Gherkin grammar. A step handler gets them as
/// `StepContext.doc_string` and `StepContext.table`.
///
/// ## Example
///
/// ### Build a step <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/step.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{Given, Step}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
/// import gleam/option.{None}
///
/// pub fn step_holds_its_text() -> Result(AssertionResult, String) {
///   Step(
///     keyword: Given,
///     text: "I have 1 item",
///     doc_string: None,
///     data_table: None,
///     line: None,
///   )
///   |> should
///   |> match_equal(Step(
///     keyword: Given,
///     text: "I have 1 item",
///     doc_string: None,
///     data_table: None,
///     line: None,
///   ))
///   |> require_match("expected Step to be constructible")
/// }
/// ```
///
pub type Step {
  /// A parsed instruction and its optional argument.
  Step(
    /// The step keyword (Given, When, Then, And, But, *)
    keyword: StepKeyword,
    /// The step text after the keyword
    text: String,
    /// The DocString after the step, if any
    doc_string: Option(DocString),
    /// The DataTable after the step, if any
    data_table: Option(DataTable),
    /// The line of the step in the feature text, from the parser. `None`
    /// for a step that no parser read, such as an inline step. A failure
    /// in the step names this line in the report.
    line: Option(Int),
  )
}

// ============================================================================
// Background
// ============================================================================

/// Steps that run before each scenario of a Feature or a Rule.
///
/// A Feature can have one Background. Each Rule can also have one
/// Background. The steps of a Feature Background run before the steps of a
/// Rule Background, and both run before the steps of the scenario.
///
/// ## Example
///
/// ### Make an empty background <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/empty_background.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{Background, empty_background}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
/// import gleam/option.{None}
///
/// pub fn empty_background_has_no_steps() -> Result(AssertionResult, String) {
///   empty_background()
///   |> should
///   |> match_equal(Background(name: "", description: None, steps: []))
///   |> require_match("expected empty background")
/// }
/// ```
///
pub type Background {
  /// Steps to run before each scenario in scope.
  Background(
    /// The text after `Background:`. It is `""` when the line has no name.
    name: String,
    /// The free text below the `Background:` line, if there is some.
    description: Option(String),
    /// The steps, in file order.
    steps: List(Step),
  )
}

// ============================================================================
// Examples (for Scenario Outline)
// ============================================================================

/// The table of an `Examples:` section.
///
/// The first row of the table is the header row. Each other row makes one
/// scenario, with each `<placeholder>` replaced by the value in its column.
///
/// ## Example
///
/// ### Build an examples table <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/examples_table.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{ExamplesTable}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
///
/// pub fn examples_table_holds_rows() -> Result(AssertionResult, String) {
///   ExamplesTable(headers: ["quantity"], rows: [["1"], ["5"]])
///   |> should
///   |> match_equal(ExamplesTable(headers: ["quantity"], rows: [["1"], ["5"]]))
///   |> require_match("expected ExamplesTable to be constructible")
/// }
/// ```
pub type ExamplesTable {
  /// Bind each example row to its column headings.
  ExamplesTable(
    /// Column headers (e.g., ["quantity", "product"])
    headers: List(String),
    /// Data rows, each containing values for all columns
    rows: List(List(String)),
  )
}

/// One `Examples:` (or `Scenarios:`) section of a scenario.
///
/// A scenario can have more than one `Examples` section. Every row of every
/// section runs. The tags of an `Examples` section apply to the scenarios
/// that its rows make.
///
/// ## Example
///
/// ### Build an Examples section <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/examples.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{Examples, ExamplesTable}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
/// import gleam/option.{None, Some}
///
/// pub fn examples_hold_a_table() -> Result(AssertionResult, String) {
///   let table = ExamplesTable(headers: ["quantity"], rows: [["1"]])
///
///   Examples(name: "Small", description: None, tags: ["fast"], table: Some(table))
///   |> should
///   |> match_equal(Examples(
///     name: "Small",
///     description: None,
///     tags: ["fast"],
///     table: Some(table),
///   ))
///   |> require_match("expected Examples to be constructible")
/// }
/// ```
///
pub type Examples {
  /// A named set of rows for a scenario outline.
  Examples(
    /// The text after `Examples:`. It is `""` when the line has no name.
    name: String,
    /// The free text below the `Examples:` line, if there is some.
    description: Option(String),
    /// The tags on the lines above the `Examples:` line, without the `@`.
    tags: List(String),
    /// The table, or `None` when the section has no table rows.
    table: Option(ExamplesTable),
  )
}

// ============================================================================
// Scenario Types
// ============================================================================

/// The keyword that starts a scenario.
///
/// Gherkin has two synonyms for a scenario and two synonyms for a scenario
/// outline. The keyword does not change how the scenario runs: a scenario
/// with `Examples` runs one time for each example row, and a scenario without
/// `Examples` runs one time.
///
/// ## Example
///
/// ### Turn a Scenario Outline keyword into text <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/scenario_keyword.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{
///   KeywordScenarioOutline, scenario_keyword_to_string,
/// }
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
///
/// pub fn scenario_outline_reads_as_scenario_outline() -> Result(
///   AssertionResult,
///   String,
/// ) {
///   scenario_keyword_to_string(KeywordScenarioOutline)
///   |> should
///   |> match_equal("Scenario Outline")
///   |> require_match("expected Scenario Outline")
/// }
/// ```
///
pub type ScenarioKeyword {
  /// `Scenario:`
  KeywordScenario
  /// `Example:`, a synonym for `Scenario:`
  KeywordExample
  /// `Scenario Outline:`
  KeywordScenarioOutline
  /// `Scenario Template:`, a synonym for `Scenario Outline:`
  KeywordScenarioTemplate
}

/// A scenario within a Feature or a Rule.
///
/// A scenario with no `examples` runs one time. A scenario with `examples`
/// runs one time for each row of each `Examples` table, with each
/// `<placeholder>` in the step text replaced by the value in its column.
///
/// ## Example
///
/// ### Build a scenario <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/scenario.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{Given, KeywordScenario, Scenario, Step}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
/// import gleam/option.{None}
///
/// pub fn scenario_holds_its_name() -> Result(AssertionResult, String) {
///   let step =
///     Step(
///       keyword: Given,
///       text: "I have 1 item",
///       doc_string: None,
///       data_table: None,
///       line: None,
///     )
///   let scenario =
///     Scenario(
///       keyword: KeywordScenario,
///       name: "Example scenario",
///       description: None,
///       tags: [],
///       steps: [step],
///       examples: [],
///     )
///
///   scenario.name
///   |> should
///   |> match_equal("Example scenario")
///   |> require_match("expected Scenario to be constructible")
/// }
/// ```
///
pub type Scenario {
  /// The scenario steps and any example sections.
  Scenario(
    /// The keyword that started the scenario
    keyword: ScenarioKeyword,
    /// The scenario name
    name: String,
    /// The free text below the scenario line, if there is some.
    description: Option(String),
    /// Tags applied to this scenario (e.g., @slow, @wip), without the `@`
    tags: List(String),
    /// The steps to execute. Outline steps use `<placeholder>` text.
    steps: List(Step),
    /// The `Examples` sections, in file order
    examples: List(Examples),
  )
}

// ============================================================================
// Rule
// ============================================================================

/// A `Rule:` section of a Feature.
///
/// A Rule groups scenarios that show one business rule. A Rule can have its
/// own Background. Its steps run after the steps of the Feature Background.
///
/// ## Example
///
/// ### Build a rule <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/rule.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{Rule}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
/// import gleam/option.{None}
///
/// pub fn rule_holds_its_name() -> Result(AssertionResult, String) {
///   Rule(
///     name: "Stock",
///     description: None,
///     tags: [],
///     background: None,
///     scenarios: [],
///   )
///   |> should
///   |> match_equal(
///     Rule(
///       name: "Stock",
///       description: None,
///       tags: [],
///       background: None,
///       scenarios: [],
///     ),
///   )
///   |> require_match("expected Rule to be constructible")
/// }
/// ```
///
pub type Rule {
  /// Group related scenarios under a business rule.
  Rule(
    /// The text after `Rule:`. It is `""` when the line has no name.
    name: String,
    /// The free text below the `Rule:` line, if there is some.
    description: Option(String),
    /// The tags on the lines above the `Rule:` line, without the `@`.
    tags: List(String),
    /// The Background of this Rule, if it has one
    background: Option(Background),
    /// The scenarios of this Rule, in file order
    scenarios: List(Scenario),
  )
}

// ============================================================================
// Feature
// ============================================================================

/// A parsed Gherkin feature file.
///
/// A feature represents a complete `.feature` file containing:
/// - Metadata (name, description, tags)
/// - An optional Background
/// - Scenarios that are not in a Rule
/// - Rules, each with an optional Background and its own scenarios
///
/// Gherkin puts these in a fixed order: the Background first, then the
/// scenarios, then the Rules. The fields keep that order.
///
/// ## Example
///
/// ### Build a feature <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/feature.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{Feature, Given, KeywordScenario, Scenario, Step}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
/// import gleam/option.{None}
///
/// pub fn feature_holds_its_name() -> Result(AssertionResult, String) {
///   let step =
///     Step(
///       keyword: Given,
///       text: "I have 1 item",
///       doc_string: None,
///       data_table: None,
///       line: None,
///     )
///   let scenario =
///     Scenario(
///       keyword: KeywordScenario,
///       name: "Example scenario",
///       description: None,
///       tags: [],
///       steps: [step],
///       examples: [],
///     )
///
///   let feature =
///     Feature(
///       name: "Example feature",
///       source: None,
///       description: None,
///       tags: [],
///       background: None,
///       scenarios: [scenario],
///       rules: [],
///     )
///
///   feature.name
///   |> should
///   |> match_equal("Example feature")
///   |> require_match("expected Feature to be constructible")
/// }
/// ```
///
pub type Feature {
  /// A feature with its background, scenarios and rules.
  Feature(
    /// The feature name (from the Feature: line)
    name: String,
    /// Optional source identifier (typically the .feature file path)
    source: Option(String),
    /// Optional description text below the feature name. Each line keeps
    /// its leading whitespace, as in the file.
    description: Option(String),
    /// Tags applied to the feature (inherited by all scenarios)
    tags: List(String),
    /// Optional background steps run before each scenario
    background: Option(Background),
    /// The scenarios that are not in a Rule
    scenarios: List(Scenario),
    /// The Rules, in file order
    rules: List(Rule),
  )
}

/// A continuation must follow a step with a definite phase.
pub type PhaseError {
  /// This keyword had no preceding Given, When or Then step.
  MissingPhase(keyword: StepKeyword)
}

// ============================================================================
// Helper Functions
// ============================================================================

/// Convert a ScenarioKeyword to the keyword text used in a `.feature` file.
///
/// ## Example
///
/// ### Turn an Example keyword into text <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/scenario_keyword_to_string.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{KeywordExample, scenario_keyword_to_string}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
///
/// pub fn example_reads_as_example() -> Result(AssertionResult, String) {
///   scenario_keyword_to_string(KeywordExample)
///   |> should
///   |> match_equal("Example")
///   |> require_match("expected Example")
/// }
/// ```
///
pub fn scenario_keyword_to_string(keyword keyword: ScenarioKeyword) -> String {
  case keyword {
    KeywordScenario -> "Scenario"
    KeywordExample -> "Example"
    KeywordScenarioOutline -> "Scenario Outline"
    KeywordScenarioTemplate -> "Scenario Template"
  }
}

/// Convert a StepKeyword to its string representation.
///
/// ## Example
///
/// ### Turn a step keyword into text <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/keyword_to_string.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{Given, keyword_to_string}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
///
/// pub fn given_reads_as_given() -> Result(AssertionResult, String) {
///   keyword_to_string(Given)
///   |> should
///   |> match_equal("Given")
///   |> require_match("expected Given")
/// }
/// ```
///
pub fn keyword_to_string(keyword keyword: StepKeyword) -> String {
  case keyword {
    Given -> "Given"
    When -> "When"
    Then -> "Then"
    And -> "And"
    But -> "But"
    Asterisk -> "*"
  }
}

/// Parse a string to a StepKeyword.
///
/// Returns the keyword if recognized, or None for unknown strings.
///
/// ## Example
///
/// ### Read a step keyword from text <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/keyword_from_string.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{Then, parse_keyword}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
/// import gleam/option.{Some}
///
/// pub fn then_text_reads_as_then() -> Result(AssertionResult, String) {
///   parse_keyword("Then")
///   |> should
///   |> match_equal(Some(Then))
///   |> require_match("expected Some(Then)")
/// }
/// ```
///
pub fn parse_keyword(text text: String) -> Option(StepKeyword) {
  case text {
    "Given" -> Some(Given)
    "When" -> Some(When)
    "Then" -> Some(Then)
    "And" -> Some(And)
    "But" -> Some(But)
    "*" -> Some(Asterisk)
    _ -> None
  }
}

/// Find the phase of a step from its keyword and the phase of the step
/// before it.
///
/// `Given`, `When` and `Then` give their own phase. `And`, `But` and `*` give
/// the phase of the step before them, so they need a previous phase. With no
/// previous phase (`None`), they give `Error(MissingPhase(keyword))`: a scenario cannot start
/// with `And`, `But` or `*` unless a Background step comes before it.
///
/// ## Example
///
/// ### Resolve the phase of an And step <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/resolve_phase.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{And, GivenPhase, find_phase}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
/// import gleam/option.{Some}
///
/// pub fn and_after_given_is_a_given_step() -> Result(AssertionResult, String) {
///   find_phase(keyword: And, previous: Some(GivenPhase))
///   |> should
///   |> match_equal(Ok(GivenPhase))
///   |> require_match("expected And after Given to be a Given step")
/// }
/// ```
///
pub fn find_phase(
  keyword keyword: StepKeyword,
  previous previous: Option(StepPhase),
) -> Result(StepPhase, PhaseError) {
  case keyword {
    Given -> Ok(GivenPhase)
    When -> Ok(WhenPhase)
    Then -> Ok(ThenPhase)
    And -> to_result(previous, MissingPhase(keyword))
    But -> to_result(previous, MissingPhase(keyword))
    Asterisk -> to_result(previous, MissingPhase(keyword))
  }
}

/// Convert a StepPhase to the name of its keyword.
///
/// ## Example
///
/// ### Turn a phase into text <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/phase_to_string.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{WhenPhase, phase_to_string}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
///
/// pub fn when_phase_reads_as_when() -> Result(AssertionResult, String) {
///   phase_to_string(WhenPhase)
///   |> should
///   |> match_equal("When")
///   |> require_match("expected When")
/// }
/// ```
///
pub fn phase_to_string(phase phase: StepPhase) -> String {
  case phase {
    GivenPhase -> "Given"
    WhenPhase -> "When"
    ThenPhase -> "Then"
  }
}

/// Create an empty examples table.
///
/// Useful as a default value or for testing.
///
/// ## Example
///
/// ### Make an empty examples table <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/empty_examples.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{ExamplesTable, empty_examples}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
///
/// pub fn empty_examples_have_no_rows() -> Result(AssertionResult, String) {
///   empty_examples()
///   |> should
///   |> match_equal(ExamplesTable(headers: [], rows: []))
///   |> require_match("expected empty examples table")
/// }
/// ```
///
pub fn empty_examples() -> ExamplesTable {
  ExamplesTable(headers: [], rows: [])
}

/// Create an empty background.
///
/// Useful as a default value or for testing.
///
/// ## Example
///
/// ### Make an empty background <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/types/empty_background.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/types.{Background, empty_background}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
/// import gleam/option.{None}
///
/// pub fn empty_background_has_no_steps() -> Result(AssertionResult, String) {
///   empty_background()
///   |> should
///   |> match_equal(Background(name: "", description: None, steps: []))
///   |> require_match("expected empty background")
/// }
/// ```
///
pub fn empty_background() -> Background {
  Background(name: "", description: None, steps: [])
}

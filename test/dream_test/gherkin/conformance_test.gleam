//// Conformance tests against the official Gherkin test files.
////
//// The fixtures in `test/fixtures/gherkin_conformance` come from the
//// cucumber/gherkin repository. See the README there for the source, the
//// license and the files that are not here.
////
//// Each good file has a `.expected` file. A script made it from the
//// official `.ast.ndjson` file of the same name. The test renders the parsed
//// Feature in the same text format and compares the two texts.

import dream_test/file.{type FileError, read}
import dream_test/gherkin/parser.{
  ExamplesLine, FeatureLine, InconsistentCellCount, InvalidFeatureFile,
  MissingFeature, MissingPreviousStep, ParseError, RepeatedDocString, RuleLine,
  ScenarioLine, TagContainsWhitespace, TagLine, UnclosedDocString,
  UnexpectedEndOfFile, UnexpectedLine, UnsupportedLanguage,
  feature_file_error_to_string, parse_file,
}
import dream_test/gherkin/types.{
  type Background, type DataTable, type DocString, type Examples,
  type ExamplesTable, type Feature, type Rule, type Scenario, type Step,
  Asterisk, DataTable, DocString, keyword_to_string, scenario_keyword_to_string,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, group, it}
import gleam/list.{append, flat_map, flatten, map}
import gleam/option.{type Option, None, Some}
import gleam/string.{join, repeat, replace}

const good_directory = "test/fixtures/gherkin_conformance/good/"

const good_files = [
  "background", "complex_background", "datatables", "datatables_with_new_lines",
  "descriptions.crlf", "descriptions", "descriptions_with_comments",
  "docstrings.crlf", "docstrings", "escaped_pipes", "example_token_multiple",
  "example_tokens_everywhere", "extra_table_content", "incomplete_feature_1",
  "incomplete_feature_2", "language", "minimal-example", "minimal.crlf",
  "minimal", "padded_example", "readme_example", "rule", "rule_with_tag",
  "rule_without_name_and_description", "scenario_outline",
  "scenario_outline_no_newline", "scenario_outline_with_docstring",
  "scenario_outline_with_value_with_dollar_sign",
  "scenario_outline_with_value_with_trailing_backslash",
  "scenario_outlines_with_tags", "several_examples",
  "step_with_datatable_and_docstring", "tagged_feature_with_scenario_outline",
  "tags", "trim_space", "trim_tab", "very_long",
]

pub fn tests() {
  describe("Gherkin conformance", [
    group("good files", map(good_files, good_file_test)),
    group("bad files", [
      bad_file_test(
        "test/fixtures/gherkin_conformance/bad/backslash_at_end_of_line_in_datatable.feature",
        ParseError(line: 5, problem: InconsistentCellCount(1, 0)),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/bad/file_ends_with_open_docstring.feature",
        ParseError(line: 5, problem: UnclosedDocString(opened_on_line: 4)),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/bad/inconsistent_cell_count.feature",
        ParseError(line: 6, problem: InconsistentCellCount(2, 1)),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/bad/invalid_language.feature",
        ParseError(line: 1, problem: UnsupportedLanguage("no-such")),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/bad/multiple_parser_errors.feature",
        ParseError(
          line: 2,
          problem: UnexpectedLine("invalid line here", [TagLine, FeatureLine]),
        ),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/bad/not_gherkin.feature",
        ParseError(
          line: 1,
          problem: UnexpectedLine("not gherkin", [TagLine, FeatureLine]),
        ),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/bad/repeated_step_docstring.feature",
        ParseError(line: 8, problem: RepeatedDocString),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/bad/single_parser_error.feature",
        ParseError(
          line: 2,
          problem: UnexpectedLine("invalid line here", [TagLine, FeatureLine]),
        ),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/bad/unexpected_end_of_file.feature",
        ParseError(
          line: 3,
          problem: UnexpectedEndOfFile([TagLine, ScenarioLine, RuleLine]),
        ),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/bad/unexpected_eof.feature",
        ParseError(
          line: 7,
          problem: UnexpectedEndOfFile([
            TagLine,
            ExamplesLine,
            ScenarioLine,
            RuleLine,
          ]),
        ),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/bad/unfinished_datatable.feature",
        ParseError(line: 5, problem: InconsistentCellCount(1, 0)),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/bad/whitespace_in_tags.feature",
        ParseError(
          line: 3,
          problem: TagContainsWhitespace("a tag containing whitespace"),
        ),
      ),
    ]),
    group("good files that dream_test rejects on purpose", [
      bad_file_test(
        "test/fixtures/gherkin_conformance/differs/conjunctions.feature",
        ParseError(line: 18, problem: MissingPreviousStep(Asterisk, "a")),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/differs/star-keywords.feature",
        ParseError(
          line: 7,
          problem: MissingPreviousStep(Asterisk, "Betelgeuse"),
        ),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/differs/incomplete_background_1.feature",
        ParseError(line: 6, problem: MissingPreviousStep(Asterisk, "a step")),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/differs/incomplete_background_2.feature",
        ParseError(line: 7, problem: MissingPreviousStep(Asterisk, "a step")),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/differs/incomplete_scenario.feature",
        ParseError(line: 4, problem: MissingPreviousStep(Asterisk, "a step")),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/differs/incomplete_scenario_outline.feature",
        ParseError(line: 4, problem: MissingPreviousStep(Asterisk, "a step")),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/differs/empty.feature",
        ParseError(line: 1, problem: MissingFeature),
      ),
      bad_file_test(
        "test/fixtures/gherkin_conformance/differs/incomplete_feature_3.feature",
        ParseError(line: 2, problem: MissingFeature),
      ),
    ]),
  ])
}

fn good_file_test(name: String) {
  it(name, fn() {
    // Arrange
    let feature_path = good_directory <> name <> ".feature"
    let expected_path = good_directory <> name <> ".expected"

    // Act
    let actual_value = render_file(feature_path)

    // Assert
    actual_value
    |> should
    |> match_equal(read(expected_path))
    |> require_match("expected the parsed Feature to match the official AST")
  })
}

fn bad_file_test(path: String, expected: parser.ParseError) {
  it(path, fn() {
    // Act
    let actual_value = parse_file(path)

    // Assert
    actual_value
    |> should
    |> match_equal(Error(InvalidFeatureFile(path: path, error: expected)))
    |> require_match("expected the parse error of the official test file")
  })
}

// ============================================================================
// Canonical rendering (the same format as the .expected files)
// ============================================================================

fn render_file(path: String) -> Result(String, FileError) {
  case parse_file(path) {
    Ok(feature) -> Ok(render_feature(feature))
    Error(error) -> Ok(feature_file_error_to_string(error))
  }
}

fn render_feature(feature: Feature) -> String {
  let lines =
    flatten([
      [line(0, "feature " <> quote(feature.name))],
      render_tags(1, feature.tags),
      render_description(1, feature.description),
      render_background(1, feature.background),
      flat_map(feature.scenarios, render_scenario(1, _)),
      flat_map(feature.rules, render_rule),
    ])
  join(lines, "\n") <> "\n"
}

fn render_rule(rule: Rule) -> List(String) {
  flatten([
    [line(1, "rule " <> quote(rule.name))],
    render_tags(2, rule.tags),
    render_description(2, rule.description),
    render_background(2, rule.background),
    flat_map(rule.scenarios, render_scenario(2, _)),
  ])
}

fn render_background(
  depth: Int,
  background: Option(Background),
) -> List(String) {
  case background {
    None -> []
    Some(background) ->
      flatten([
        [line(depth, "background " <> quote(background.name))],
        render_description(depth + 1, background.description),
        flat_map(background.steps, render_step(depth + 1, _)),
      ])
  }
}

fn render_scenario(depth: Int, scenario: Scenario) -> List(String) {
  flatten([
    [
      line(
        depth,
        "scenario "
          <> quote(scenario_keyword_to_string(scenario.keyword))
          <> " "
          <> quote(scenario.name),
      ),
    ],
    render_tags(depth + 1, scenario.tags),
    render_description(depth + 1, scenario.description),
    flat_map(scenario.steps, render_step(depth + 1, _)),
    flat_map(scenario.examples, render_examples(depth + 1, _)),
  ])
}

fn render_examples(depth: Int, examples: Examples) -> List(String) {
  flatten([
    [line(depth, "examples " <> quote(examples.name))],
    render_tags(depth + 1, examples.tags),
    render_description(depth + 1, examples.description),
    render_examples_table(depth + 1, examples.table),
  ])
}

fn render_examples_table(
  depth: Int,
  table: Option(ExamplesTable),
) -> List(String) {
  case table {
    None -> []
    Some(table) -> [
      render_row(depth, "header", table.headers),
      ..map(table.rows, render_row(depth, "row", _))
    ]
  }
}

fn render_step(depth: Int, step: Step) -> List(String) {
  [
    line(
      depth,
      "step "
        <> quote(keyword_to_string(step.keyword))
        <> " "
        <> quote(step.text),
    ),
    ..append(
      render_doc_string(depth + 1, step.doc_string),
      render_data_table(depth + 1, step.data_table),
    )
  ]
}

fn render_doc_string(
  depth: Int,
  doc_string: Option(DocString),
) -> List(String) {
  case doc_string {
    None -> []
    Some(DocString(content, None)) -> [
      line(depth, "docstring none " <> quote(content)),
    ]
    Some(DocString(content, Some(media_type))) -> [
      line(depth, "docstring " <> quote(media_type) <> " " <> quote(content)),
    ]
  }
}

fn render_data_table(
  depth: Int,
  data_table: Option(DataTable),
) -> List(String) {
  case data_table {
    None -> []
    Some(DataTable(rows)) -> [
      line(depth, "table"),
      ..map(rows, render_row(depth + 1, "row", _))
    ]
  }
}

fn render_row(depth: Int, label: String, cells: List(String)) -> String {
  line(depth, label <> " " <> join(map(cells, quote), " "))
}

fn render_tags(depth: Int, tags: List(String)) -> List(String) {
  case tags {
    [] -> []
    _ -> [line(depth, "tags " <> join(map(tags, quote), " "))]
  }
}

fn render_description(depth: Int, description: Option(String)) -> List(String) {
  case description {
    None -> []
    Some(text) -> [line(depth, "description " <> quote(text))]
  }
}

fn line(depth: Int, text: String) -> String {
  repeat("  ", depth) <> text
}

fn quote(text: String) -> String {
  let escaped =
    text
    |> replace("\\", "\\\\")
    |> replace("\"", "\\\"")
    |> replace("\n", "\\n")
  "\"" <> escaped <> "\""
}

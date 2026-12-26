# Dream Test 4.0.0 Release Notes

**Release Date:** not released yet

This version brings typed failure handling to test infrastructure and a new API for test suites.

## Key Highlights

This major release changes the names of matchers, report helpers and configuration steps. Failures in discovery, polling, actor startup, snapshots, the sandbox and Gherkin now carry the information needed to decide what to do next. Upgrade the test entry point, helpers and examples together.

## What's New

- Start an isolated clock with `start_test_clock(at_ms: 0)` inside any test. Use `get_next_timer(time, worker)` to wait for that worker’s next registration without setting up a notification subject.
- Use `dream_test/clock` to inject real Erlang time or an isolated frozen clock. Inspect pending timers, observe registrations from workers and advance time explicitly.
- Hosts can supply their own arguments through `runner.set_arguments` and validate a requested test selection with `dream_test/selection` before starting a run.
- `dream_test/errors` provides 13 conversions to Dream Errors 2. Each conversion keeps the original typed cause. Use the relevant formatter only at a reporting boundary.
- The repository runs the published Dream Standards package and additionally checks for dropped assertions and comparisons passed to Boolean matchers under the 4.x names.

### Breaking changes to assertions and reports

Replace `be_equal` with `match_equal` and end the pipeline with `require_match` in place of `or_fail_with`. A failed match still returns `Ok(AssertionFailed(...))`. The error parameter is now generic so the enclosing callback can choose its own error type. The operators in failure output such as `be_equal` are report data and keep their previous spelling.

### Operations that can fail

- Handle `SearchFailed(reasons)` in discovery. The list preserves each search diagnostic.
- Match `DuplicateDefinition` when inserting a step. Registry validation returns the conflicting definitions. Step lookup and capture access use `StepError`, which distinguishes invalid definitions, missing steps, missing captures and wrong capture types. A leading And or But gives `MissingPhase(keyword)`.
- Handle the file error from snapshot deletion directly. The path and cause are available without parsing text.
- Bind the subject inside `Ok` when starting an actor or counter. Match the original OTP `StartError` on failure. Use `format_start_error` when a test callback needs a message.
- `run_until_ready` keeps `Ready` and `TimedOut`. For `run_until_some`, match `Ok(value)` or `Error(DeadlineReached(last_error))`. `None` means the deadline passed before the first attempt. `Some(reason)` holds the most recent error.
- Match `CallbackCrashed` for a trapped exception or `SetupExited` for a stopped setup process. The callback error carries the class, reason, stack and description. Use `format_sandbox_error` to produce a message.

### Changed return types

The left column uses the 3.1 names. Arguments retain their order and labels. The module and name tables below give each new import.

| 3.1 operation | 3.1 return | 4.0 return |
|---|---|---|
| `dream_test/discover.list_modules` | `Result(List(String), String)` | `Result(List(String), DiscoveryError)` |
| `dream_test/gherkin/step_trie.insert` | `Result(StepTrie(a), String)` | `Result(StepTrie(a), DefinitionError)` |
| `dream_test/gherkin/steps.find_step` | `Result(StepMatch(StepDefinition(a)), String)` | `Result(StepMatch(StepDefinition(a)), StepError)` |
| `dream_test/gherkin/steps.get_float` | `Result(Float, String)` | `Result(Float, StepError)` |
| `dream_test/gherkin/steps.get_int` | `Result(Int, String)` | `Result(Int, StepError)` |
| `dream_test/gherkin/steps.get_string` | `Result(String, String)` | `Result(String, StepError)` |
| `dream_test/gherkin/steps.get_word` | `Result(String, String)` | `Result(String, StepError)` |
| `dream_test/gherkin/steps.validate` | `Result(Nil, String)` | `Result(Nil, StepError)` |
| `dream_test/gherkin/types.resolve_phase` | `Result(StepPhase, Nil)` | `Result(StepPhase, PhaseError)` |
| `dream_test/matchers.or_fail_with` | `Result(AssertionResult, String)` | `Result(AssertionResult, b)` |
| `dream_test/matchers.clear_snapshot` | `Result(Nil, String)` | `Result(Nil, FileError)` |
| `dream_test/matchers.clear_snapshots_in_directory` | `Result(Int, String)` | `Result(Int, FileError)` |
| `dream_test/matchers/snapshot.clear_snapshot` | `Result(Nil, String)` | `Result(Nil, FileError)` |
| `dream_test/matchers/snapshot.clear_snapshots_in_directory` | `Result(Int, String)` | `Result(Int, FileError)` |
| `dream_test/process.await_some` | `PollResult(a)` | `Result(a, PollError(b))` |
| `dream_test/process.start_actor` | `Subject(b)` | `Result(Subject(b), StartError)` |
| `dream_test/process.start_counter` | `Subject(CounterMessage)` | `Result(Subject(CounterMessage), StartError)` |
| `dream_test/process.start_counter_with` | `Subject(CounterMessage)` | `Result(Subject(CounterMessage), StartError)` |
| `dream_test/sandbox.check_setup_process` | `Result(SetupProcess(a, b), String)` | `Result(SetupProcess(a, b), SandboxError)` |
| `dream_test/sandbox.run_catching` | `Result(b, String)` | `Result(b, SandboxError)` |

## Testing

On a Mac13,1 running macOS 27.2.1, all 1,372 tests passed and covered all 4,473 executable source lines. The separate documentation suite ran 739 examples. It passed 732 and demonstrated three skipped and four pending cases.

The local release checks use Gleam 1.19.2 and Erlang/OTP 29. CI uses Erlang/OTP 28. Native line coverage needs the JIT. See the [locked packages](../manifest.toml) and [tested dependency versions](../COMPATIBILITY.md). The [constraint analysis](../CONSTRAINT_ANALYSIS.md) describes the input to Rangefinder, before the lock changed.

Run `gleam build --warnings-as-errors` and `gleam test` in each project that uses Dream Test. Check custom runner hooks, reporters, failure output, snapshot cleanup and timeout paths. In this repository `make check BASE=release/4.0.0` includes standards, the self-hosted suite, the source coverage gate, HexDocs and snippet tests. Run `make examples` and `make recording` for the other projects.

## Upgrading

### Migration Guide

1. Once the release is available on Hex, set `dream_test = ">= 4.0.0 and < 5.0.0"` in `[dev-dependencies]` and run `gleam deps update dream_test`. Check that any direct Dream Errors dependency permits version 2. If you pin dependencies, allow `gleam_erlang` from 1.1.0, `gleam_otp` from 1.3.0 and `gleam_stdlib` from 1.0.0 within their 1.x series. Refresh any lock that still selects an older version.
2. Update import paths first. The `dream_test/matchers` facade remains available. Individual matcher modules move under `dream_test/matcher`.
3. Rename imports and their uses, including function values passed to higher-order functions. Leave data fields and report keys unchanged. There are no forwarding aliases.
4. Adapt the result handling above, then rerun the checks. Update custom assertion checkers to recognize `require_match`, `match_true` and `match_false`.

### Module moves

| 3.1 import | 4.0 import |
|---|---|
| `dream_test/coverage/cobertura` | `dream_test/coverage_reports/cobertura` |
| `dream_test/coverage/format` | `dream_test/coverage_reports/text` |
| `dream_test/coverage/html` | `dream_test/coverage_reports/html` |
| `dream_test/coverage/json_summary` | `dream_test/coverage_reports/json_summary` |
| `dream_test/coverage/markdown` | `dream_test/coverage_reports/markdown` |
| `dream_test/coverage/report` | `dream_test/coverage_reports/report` |
| `dream_test/matchers/boolean` | `dream_test/matcher/boolean` |
| `dream_test/matchers/collection` | `dream_test/matcher/collection` |
| `dream_test/matchers/comparison` | `dream_test/matcher/comparison` |
| `dream_test/matchers/equality` | `dream_test/matcher/equality` |
| `dream_test/matchers/option` | `dream_test/matcher/option` |
| `dream_test/matchers/result` | `dream_test/matcher/result` |
| `dream_test/matchers/snapshot` | `dream_test/matcher/snapshot` |
| `dream_test/matchers/string` | `dream_test/matcher/string` |

### Renamed exports

This list includes both the matcher facade and the individual modules. Entries include exported function values.

| 3.1 export | 4.0 export |
|---|---|
| `dream_test/coverage.below_minimum_hit` | `dream_test/coverage.get_below_minimum_hit` |
| `dream_test/coverage.below_minimum_lines_needed` | `dream_test/coverage.get_lines_needed` |
| `dream_test/coverage.below_minimum_source_path` | `dream_test/coverage.get_below_minimum_source_path` |
| `dream_test/coverage.below_minimum_total` | `dream_test/coverage.get_below_minimum_total` |
| `dream_test/coverage.check_minimum` | `dream_test/coverage.validate_minimum` |
| `dream_test/coverage.check_minimum_per_file` | `dream_test/coverage.validate_minimum_per_file` |
| `dream_test/coverage.cobertura_path` | `dream_test/coverage.set_cobertura_path` |
| `dream_test/coverage.exclude_with_reason` | `dream_test/coverage.omit_with_reason` |
| `dream_test/coverage.hide_complete` | `dream_test/coverage.omit_complete_files` |
| `dream_test/coverage.hides_complete` | `dream_test/coverage.is_hiding_complete` |
| `dream_test/coverage.html_file` | `dream_test/coverage.set_html_file` |
| `dream_test/coverage.html_path` | `dream_test/coverage.set_html_path` |
| `dream_test/coverage.json_path` | `dream_test/coverage.set_json_path` |
| `dream_test/coverage.lcov_file` | `dream_test/coverage.get_lcov_file` |
| `dream_test/coverage.lcov_path` | `dream_test/coverage.set_lcov_path` |
| `dream_test/coverage.markdown_path` | `dream_test/coverage.set_markdown_path` |
| `dream_test/coverage.merge_lcov` | `dream_test/coverage.add_lcov_source` |
| `dream_test/coverage.minimum_per_file` | `dream_test/coverage.get_minimum_per_file` |
| `dream_test/coverage.minimum_percent` | `dream_test/coverage.set_minimum_percent` |
| `dream_test/coverage.minimum_percent_per_file` | `dream_test/coverage.set_minimum_percent_per_file` |
| `dream_test/coverage.no_lcov` | `dream_test/coverage.omit_lcov` |
| `dream_test/coverage.show_excluded` | `dream_test/coverage.set_show_excluded` |
| `dream_test/coverage.show_missing` | `dream_test/coverage.set_show_missing` |
| `dream_test/coverage.shows_excluded` | `dream_test/coverage.is_showing_excluded` |
| `dream_test/coverage.shows_missing` | `dream_test/coverage.is_showing_missing` |
| `dream_test/coverage.sorts_by_coverage` | `dream_test/coverage.is_sorted_by_coverage` |
| `dream_test/coverage.source_directory` | `dream_test/coverage.set_source_directory` |
| `dream_test/coverage.uses_color` | `dream_test/coverage.is_color_enabled` |
| `dream_test/coverage/format.escape_markup` | `dream_test/coverage_reports/text.format_safe_markup` |
| `dream_test/coverage/format.excluded_file` | `dream_test/coverage_reports/text.format_excluded_file` |
| `dream_test/coverage/format.excluded_summary` | `dream_test/coverage_reports/text.format_excluded_summary` |
| `dream_test/coverage/format.file_count` | `dream_test/coverage_reports/text.format_file_count` |
| `dream_test/coverage/format.ignored_range` | `dream_test/coverage_reports/text.format_ignored_range` |
| `dream_test/coverage/format.line_counts` | `dream_test/coverage_reports/text.format_line_counts` |
| `dream_test/coverage/format.line_range` | `dream_test/coverage_reports/text.format_line_range` |
| `dream_test/coverage/format.missed_lines` | `dream_test/coverage_reports/text.format_missed_lines` |
| `dream_test/coverage/html.page_path` | `dream_test/coverage_reports/html.get_page_path` |
| `dream_test/coverage/html.source_page` | `dream_test/coverage_reports/html.format_source_page` |
| `dream_test/coverage/json_summary.minimum_percent` | `dream_test/coverage_reports/json_summary.set_minimum_percent` |
| `dream_test/coverage/json_summary.minimum_percent_per_file` | `dream_test/coverage_reports/json_summary.set_minimum_percent_per_file` |
| `dream_test/coverage/report.excluded_files` | `dream_test/coverage_reports/report.get_excluded_files` |
| `dream_test/coverage/report.excluded_pattern` | `dream_test/coverage_reports/report.get_excluded_pattern` |
| `dream_test/coverage/report.excluded_reason` | `dream_test/coverage_reports/report.get_excluded_reason` |
| `dream_test/coverage/report.excluded_source_path` | `dream_test/coverage_reports/report.get_excluded_source_path` |
| `dream_test/coverage/report.executable_line_count` | `dream_test/coverage_reports/report.count_executable_lines` |
| `dream_test/coverage/report.hit_line_count` | `dream_test/coverage_reports/report.count_hit_lines` |
| `dream_test/coverage/report.ignored_first_line` | `dream_test/coverage_reports/report.get_ignored_first_line` |
| `dream_test/coverage/report.ignored_last_line` | `dream_test/coverage_reports/report.get_ignored_last_line` |
| `dream_test/coverage/report.ignored_ranges` | `dream_test/coverage_reports/report.get_ignored_ranges` |
| `dream_test/coverage/report.ignored_reason` | `dream_test/coverage_reports/report.get_ignored_reason` |
| `dream_test/coverage/report.inexact_line_files` | `dream_test/coverage_reports/report.get_inexact_line_files` |
| `dream_test/coverage/report.missed_ranges` | `dream_test/coverage_reports/report.get_missed_ranges` |
| `dream_test/coverage/report.source_path` | `dream_test/coverage_reports/report.get_source_path` |
| `dream_test/coverage/report.total_executable_line_count` | `dream_test/coverage_reports/report.count_total_executable_lines` |
| `dream_test/coverage/report.total_hit_line_count` | `dream_test/coverage_reports/report.count_total_hit_lines` |
| `dream_test/discover.from_path` | `dream_test/discover.add_path` |
| `dream_test/discover.list_modules` | `dream_test/discover.find_modules` |
| `dream_test/discover.to_suite` | `dream_test/discover.load_suite` |
| `dream_test/discover.to_suites` | `dream_test/discover.load_suites` |
| `dream_test/gherkin/discover.list_files` | `dream_test/gherkin/discover.find_files` |
| `dream_test/gherkin/discover.to_suite` | `dream_test/gherkin/discover.load_feature_suite` |
| `dream_test/gherkin/discover.with_registry` | `dream_test/gherkin/discover.set_registry` |
| `dream_test/gherkin/feature.feature_with_background` | `dream_test/gherkin/feature.build_with_background` |
| `dream_test/gherkin/feature.with_tags` | `dream_test/gherkin/feature.set_tags` |
| `dream_test/gherkin/step_trie.tokenize_step_text` | `dream_test/gherkin/step_trie.split_step_text` |
| `dream_test/gherkin/steps.capture_count` | `dream_test/gherkin/steps.count_captures` |
| `dream_test/gherkin/steps.feature_suite` | `dream_test/gherkin/steps.build_feature_suite` |
| `dream_test/gherkin/steps.new_with_setup` | `dream_test/gherkin/steps.create_with_setup` |
| `dream_test/gherkin/steps.to_suite` | `dream_test/gherkin/steps.build_suite` |
| `dream_test/gherkin/types.keyword_from_string` | `dream_test/gherkin/types.parse_keyword` |
| `dream_test/gherkin/types.resolve_phase` | `dream_test/gherkin/types.find_phase` |
| `dream_test/matchers.be_at_least` | `dream_test/matchers.match_at_least` |
| `dream_test/matchers.be_at_most` | `dream_test/matchers.match_at_most` |
| `dream_test/matchers.be_between` | `dream_test/matchers.match_between` |
| `dream_test/matchers.be_empty` | `dream_test/matchers.match_empty` |
| `dream_test/matchers.be_equal` | `dream_test/matchers.match_equal` |
| `dream_test/matchers.be_error` | `dream_test/matchers.match_error` |
| `dream_test/matchers.be_false` | `dream_test/matchers.match_false` |
| `dream_test/matchers.be_greater_than` | `dream_test/matchers.match_greater_than` |
| `dream_test/matchers.be_greater_than_float` | `dream_test/matchers.match_greater_than_float` |
| `dream_test/matchers.be_in_range` | `dream_test/matchers.match_in_range` |
| `dream_test/matchers.be_less_than` | `dream_test/matchers.match_less_than` |
| `dream_test/matchers.be_less_than_float` | `dream_test/matchers.match_less_than_float` |
| `dream_test/matchers.be_none` | `dream_test/matchers.match_none` |
| `dream_test/matchers.be_ok` | `dream_test/matchers.match_ok` |
| `dream_test/matchers.be_some` | `dream_test/matchers.match_some` |
| `dream_test/matchers.be_true` | `dream_test/matchers.match_true` |
| `dream_test/matchers.clear_snapshot` | `dream_test/matchers.delete_snapshot` |
| `dream_test/matchers.clear_snapshots_in_directory` | `dream_test/matchers.delete_snapshots_in_directory` |
| `dream_test/matchers.contain_string` | `dream_test/matchers.match_substring` |
| `dream_test/matchers.end_with` | `dream_test/matchers.match_suffix` |
| `dream_test/matchers.fail_with` | `dream_test/matchers.build_failure` |
| `dream_test/matchers.have_length` | `dream_test/matchers.match_length` |
| `dream_test/matchers.not_contain` | `dream_test/matchers.match_absence` |
| `dream_test/matchers.not_equal` | `dream_test/matchers.match_unequal` |
| `dream_test/matchers.or_fail_with` | `dream_test/matchers.require_match` |
| `dream_test/matchers/boolean.be_false` | `dream_test/matcher/boolean.match_false` |
| `dream_test/matchers/boolean.be_true` | `dream_test/matcher/boolean.match_true` |
| `dream_test/matchers/collection.be_empty` | `dream_test/matcher/collection.match_empty` |
| `dream_test/matchers/collection.have_length` | `dream_test/matcher/collection.match_length` |
| `dream_test/matchers/collection.not_contain` | `dream_test/matcher/collection.match_absence` |
| `dream_test/matchers/comparison.be_at_least` | `dream_test/matcher/comparison.match_at_least` |
| `dream_test/matchers/comparison.be_at_most` | `dream_test/matcher/comparison.match_at_most` |
| `dream_test/matchers/comparison.be_between` | `dream_test/matcher/comparison.match_between` |
| `dream_test/matchers/comparison.be_greater_than` | `dream_test/matcher/comparison.match_greater_than` |
| `dream_test/matchers/comparison.be_greater_than_float` | `dream_test/matcher/comparison.match_greater_than_float` |
| `dream_test/matchers/comparison.be_in_range` | `dream_test/matcher/comparison.match_in_range` |
| `dream_test/matchers/comparison.be_less_than` | `dream_test/matcher/comparison.match_less_than` |
| `dream_test/matchers/comparison.be_less_than_float` | `dream_test/matcher/comparison.match_less_than_float` |
| `dream_test/matchers/equality.be_equal` | `dream_test/matcher/equality.match_equal` |
| `dream_test/matchers/equality.not_equal` | `dream_test/matcher/equality.match_unequal` |
| `dream_test/matchers/option.be_none` | `dream_test/matcher/option.match_none` |
| `dream_test/matchers/option.be_some` | `dream_test/matcher/option.match_some` |
| `dream_test/matchers/result.be_error` | `dream_test/matcher/result.match_error` |
| `dream_test/matchers/result.be_ok` | `dream_test/matcher/result.match_ok` |
| `dream_test/matchers/snapshot.clear_snapshot` | `dream_test/matcher/snapshot.delete_snapshot` |
| `dream_test/matchers/snapshot.clear_snapshots_in_directory` | `dream_test/matcher/snapshot.delete_snapshots_in_directory` |
| `dream_test/matchers/string.contain_string` | `dream_test/matcher/string.match_substring` |
| `dream_test/matchers/string.end_with` | `dream_test/matcher/string.match_suffix` |
| `dream_test/process.await_ready` | `dream_test/process.run_until_ready` |
| `dream_test/process.await_some` | `dream_test/process.run_until_some` |
| `dream_test/reporters/bdd.failures_only` | `dream_test/reporters/bdd.set_failures_only` |
| `dream_test/reporters/bdd.summary_only` | `dream_test/reporters/bdd.set_summary_only` |
| `dream_test/reporters/coverage.render_failure` | `dream_test/reporters/coverage.format_failure` |
| `dream_test/reporters/diff.should_diff` | `dream_test/reporters/diff.is_diff_useful` |
| `dream_test/reporters/json.report_pretty` | `dream_test/reporters/json.print_pretty` |
| `dream_test/runner.after_all_suites` | `dream_test/runner.add_after_all_suites` |
| `dream_test/runner.after_each_suite` | `dream_test/runner.add_after_each_suite` |
| `dream_test/runner.after_each_test` | `dream_test/runner.add_after_each_test` |
| `dream_test/runner.allow_no_tests` | `dream_test/runner.set_allow_no_tests` |
| `dream_test/runner.before_all_suites` | `dream_test/runner.add_before_all_suites` |
| `dream_test/runner.before_each_suite` | `dream_test/runner.add_before_each_suite` |
| `dream_test/runner.before_each_test` | `dream_test/runner.add_before_each_test` |
| `dream_test/runner.coverage_from_environment` | `dream_test/runner.load_coverage_settings` |
| `dream_test/runner.default_timeout_ms` | `dream_test/runner.set_default_timeout_ms` |
| `dream_test/runner.exit_on_failure` | `dream_test/runner.set_exit_on_failure` |
| `dream_test/runner.filter_tests` | `dream_test/runner.set_test_filter` |
| `dream_test/runner.max_concurrency` | `dream_test/runner.set_max_concurrency` |
| `dream_test/runner.progress_reporter` | `dream_test/runner.set_progress_reporter` |
| `dream_test/runner.results_reporters` | `dream_test/runner.set_results_reporters` |
| `dream_test/sandbox.check_setup_process` | `dream_test/sandbox.validate_setup_process` |
| `dream_test/sandbox.kill_and_wait` | `dream_test/sandbox.stop_and_wait` |
| `dream_test/sandbox.with_crash_reports` | `dream_test/sandbox.set_crash_reports` |
| `dream_test/suite.from_tree` | `dream_test/suite.build_from_tree` |
| `dream_test/suite.with_source` | `dream_test/suite.set_source` |
| `dream_test/types.allow_no_tests` | `dream_test/types.set_allow_no_tests` |
| `dream_test/types.failed_with_no_tests` | `dream_test/types.has_failed_without_tests` |
| `dream_test/types.full_name` | `dream_test/types.get_full_name` |
| `dream_test/types.report_hook_failures` | `dream_test/types.get_hook_failures` |
| `dream_test/types.report_reporter_crashes` | `dream_test/types.get_reporter_crashes` |
| `dream_test/types.report_tests` | `dream_test/types.get_tests` |
| `dream_test/types.setup_hook_name` | `dream_test/types.get_setup_hook_name` |
| `dream_test/types.status_from_failures` | `dream_test/types.get_status_from_failures` |
| `dream_test/types.teardown_hook_name` | `dream_test/types.get_teardown_hook_name` |
| `dream_test/types.to_assertion_result` | `dream_test/types.build_assertion_result` |
| `dream_test/vm.timeout_ms` | `dream_test/vm.set_timeout_ms` |

## Documentation

The [getting started guide](../docs/guides/getting-started.md) shows the updated assertion pipeline. The [runner guide](../docs/guides/runner-and-execution.md) and [coverage guide](../docs/guides/coverage.md) cover the new configuration steps. For older suites, the [upgrade guide](../docs/guides/upgrading-to-3.md) compares the 2.x code with tested current examples.

## Community

Report migration issues in [Dream Test issues](https://github.com/TrustBound/dream_test/issues) with the old call, the compiler message and the versions of Gleam and Erlang.

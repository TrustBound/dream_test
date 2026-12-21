# Dream Test 2.1.1 Release Notes

**Release Date:** 2026-02-02

Dream Test 2.1.1 fixes Gherkin step parsing so data tables and doc strings attach
to the correct step. Huge thanks to [Álvaro Vilanova Vidal](https://github.com/alvivi)
for finding and fixing the issue.

## Key Highlights

The parser attaches the data table or doc string to its owning step.

## What's New

### ✅ Correct Gherkin step attachments

Step parsing now keeps data tables and doc strings aligned with their intended
step, improving scenario accuracy when multiple steps include attachments.

## Files of interest

- `src/dream_test/gherkin/parser.gleam`
- `test/dream_test/gherkin/multi_table_test.gleam`
- `test/fixtures/multi_table_test.feature`

## Testing

Parse adjacent steps with different arguments and check each attachment independently.

## Upgrading

Resolve 2.1.1 within the 2.x series, refresh the lockfile and rerun the suite before adopting these changes.

## Documentation

[Browse the source and examples for 2.1.1](https://github.com/TrustBound/dream_test/tree/2.1.1).

## Community

[Report issues](https://github.com/TrustBound/dream_test/issues) with the Gleam and Erlang versions and a small reproducer.

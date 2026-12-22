# Dependency Compatibility Analysis Report

**Project**: `.`
**Generated**: 2026-12-22
**Duration**: 14m 15s

## Summary

| Metric              | Value                         |
|---------------------|-------------------------------|
| Packages analyzed   | 6                             |
| Full range found    | 6                             |
| Partial range found | 0                             |
| No range found      | 0                             |
| Skipped             | 0                             |
| Versions tested     | 214                           |
| Versions skipped    | 0 (below theoretical minimum) |

## Test Configuration

**Test commands**:
  - `gleam test`

**Include dev dependencies**: Yes
**Excluded packages**: None
**Resolve only**: No

## Combination Test Result: PASSED

All discovered minimum versions work together!

**Resolved versions at minimums**:

| Package      | Version |
|--------------|---------|
| dream_errors | 2.0.0   |
| gleam_erlang | 1.1.0   |
| gleam_json   | 3.0.2   |
| gleam_otp    | 1.3.0   |
| gleam_regexp | 1.0.0   |
| gleam_stdlib | 1.0.0   |

## Quick Wins

No quick wins identified - your version constraints are already optimal!

## Recommended gleam.toml

These are the runtime requirements in the tested manifest.

### Runtime dependencies <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/gleam.toml#L8-L14"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```toml
[dependencies]
dream_errors = ">= 2.0.0 and < 3.0.0"
gleam_erlang = ">= 1.1.0 and < 2.0.0"
gleam_json = ">= 3.0.2 and < 4.0.0"
gleam_otp = ">= 1.3.0 and < 2.0.0"
gleam_regexp = ">= 1.0.0 and < 2.0.0"
gleam_stdlib = ">= 1.0.0 and < 2.0.0"
```

## Bottleneck Analysis

These dependencies have version constraints forced by other packages:

- **gleam_erlang**: Minimum >= 1.0.0 (forced by: gleam_otp)
- **gleam_stdlib**: Minimum >= 1.0.0 (forced by: dream_errors)

## Full Compatibility Table

| Package      | Current Constraint    | Lowest | Highest | Available | Tested | Status |
|--------------|-----------------------|--------|---------|-----------|--------|--------|
| dream_errors | >= 2.0.0 and < 3.0.0  | 2.0.0  | 2.0.0   | 2         | 2      | ✅      |
| gleam_erlang | >= 1.0.0 and < 2.0.0  | 1.1.0  | 1.3.0   | 46        | 46     | ✅      |
| gleam_json   | >= 3.0.2 and < 4.0.0  | 3.0.2  | 3.1.0   | 18        | 18     | ✅      |
| gleam_otp    | >= 1.1.0 and < 2.0.0  | 1.3.0  | 1.3.0   | 39        | 39     | ✅      |
| gleam_regexp | >= 1.0.0 and < 2.0.0  | 1.0.0  | 1.1.1   | 3         | 3      | ✅      |
| gleam_stdlib | >= 0.60.0 and < 2.0.0 | 1.0.0  | 1.3.2   | 106       | 106    | ✅      |

## Resolved Dependencies at Boundaries



What other dependencies resolved to when each package was pinned at its boundaries:



### dream_errors

**At lowest**:
  - dream_errors: 2.0.0
  - gleam_erlang: 1.3.0
  - gleam_json: 3.1.0
  - gleam_otp: 1.3.0
  - gleam_regexp: 1.1.1
  - gleam_stdlib: 1.3.2

**At highest**:
  - dream_errors: 2.0.0
  - gleam_erlang: 1.3.0
  - gleam_json: 3.1.0
  - gleam_otp: 1.3.0
  - gleam_regexp: 1.1.1
  - gleam_stdlib: 1.3.2

### gleam_erlang

**At lowest**:
  - dream_errors: 2.0.0
  - gleam_erlang: 1.1.0
  - gleam_json: 3.1.0
  - gleam_otp: 1.3.0
  - gleam_regexp: 1.1.1
  - gleam_stdlib: 1.3.2

**At highest**:
  - dream_errors: 2.0.0
  - gleam_erlang: 1.3.0
  - gleam_json: 3.1.0
  - gleam_otp: 1.3.0
  - gleam_regexp: 1.1.1
  - gleam_stdlib: 1.3.2

### gleam_json

**At lowest**:
  - dream_errors: 2.0.0
  - gleam_erlang: 1.3.0
  - gleam_json: 3.0.2
  - gleam_otp: 1.3.0
  - gleam_regexp: 1.1.1
  - gleam_stdlib: 1.3.2

**At highest**:
  - dream_errors: 2.0.0
  - gleam_erlang: 1.3.0
  - gleam_json: 3.1.0
  - gleam_otp: 1.3.0
  - gleam_regexp: 1.1.1
  - gleam_stdlib: 1.3.2

### gleam_otp

**At lowest**:
  - dream_errors: 2.0.0
  - gleam_erlang: 1.3.0
  - gleam_json: 3.1.0
  - gleam_otp: 1.3.0
  - gleam_regexp: 1.1.1
  - gleam_stdlib: 1.3.2

**At highest**:
  - dream_errors: 2.0.0
  - gleam_erlang: 1.3.0
  - gleam_json: 3.1.0
  - gleam_otp: 1.3.0
  - gleam_regexp: 1.1.1
  - gleam_stdlib: 1.3.2

### gleam_regexp

**At lowest**:
  - dream_errors: 2.0.0
  - gleam_erlang: 1.3.0
  - gleam_json: 3.1.0
  - gleam_otp: 1.3.0
  - gleam_regexp: 1.0.0
  - gleam_stdlib: 1.3.2

**At highest**:
  - dream_errors: 2.0.0
  - gleam_erlang: 1.3.0
  - gleam_json: 3.1.0
  - gleam_otp: 1.3.0
  - gleam_regexp: 1.1.1
  - gleam_stdlib: 1.3.2

### gleam_stdlib

**At lowest**:
  - dream_errors: 2.0.0
  - gleam_erlang: 1.3.0
  - gleam_json: 3.1.0
  - gleam_otp: 1.3.0
  - gleam_regexp: 1.1.1
  - gleam_stdlib: 1.0.0

**At highest**:
  - dream_errors: 2.0.0
  - gleam_erlang: 1.3.0
  - gleam_json: 3.1.0
  - gleam_otp: 1.3.0
  - gleam_regexp: 1.1.1
  - gleam_stdlib: 1.3.2



## Methodology

1. Parse `gleam.toml` to extract dependencies
2. Fetch available versions for each package from Hex.pm
3. Build constraint matrix to identify theoretical minimum versions
4. For each package, use binary search to find:
   - **Lowest compatible**: Start from theoretical minimum, search upward
   - **Highest compatible**: Start from newest version, search downward
5. For each version tested:
   - Pin the package to that exact version (`== X.Y.Z`)
   - Open all other packages to `>= 0.0.0`
   - Run `gleam deps download` to verify resolution
   - Run configured test commands
6. Test all discovered minimums together (combination test)
7. Generate reports
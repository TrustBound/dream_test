# Cache App Example

A comprehensive example demonstrating all Dream Test features using AAA (Arrange-Act-Assert) black-box testing.

## Testing Philosophy

Each test follows the AAA pattern:

### An AAA test <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/cache_app/test/cache_app_test.gleam#L41-L55"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```gleam
        it("retrieves a stored value", fn() {
          // Arrange
          let cache = start()
          set(cache, "name", "Alice")

          // Act
          let result = get(cache, "name")

          // Assert
          result
          |> should
          |> match_some()
          |> match_equal("Alice")
          |> require_match("get() should return the stored value")
        }),
```

Tests interact only with the public API — no internal state inspection.

## What This Demonstrates

| Feature                                                    | Where                        |
| ---------------------------------------------------------- | ---------------------------- |
| Nested `describe`/`it` blocks                              | Throughout                   |
| `before_all` / `after_all` hooks                           | "Lifecycle hooks demo" suite |
| `before_each` / `after_each` hooks                         | "Lifecycle hooks demo" suite |
| Option matchers (`match_some`, `match_none`)                     | Basic operations             |
| Result matchers (`match_ok`, `match_error`)                      | Convenience functions        |
| Collection matchers (`contain`, `match_length`, `match_empty`) | Collection operations        |
| Boolean matchers (`match_true`, `match_false`)                   | Convenience functions        |
| Comparison matchers (`match_greater_than`)                    | Collection operations        |
| Equality matchers (`match_equal`)                             | Throughout                   |
| Assertion chaining (`match_ok() \|> match_equal()`)              | Convenience functions        |
| Runner (suite-first) (`runner.new` → `runner.run`)         | `cache_app_test.gleam`       |
| Coverage from the environment (`runner.load_coverage_settings`) | `cache_app_test.gleam` |

## Running the Tests

### Run the tests <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/scripts/examples.sh#L21-L22"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```bash
cd examples/cache_app
gleam test
```

## The Cache App

The cache itself is a simple in-memory key-value store built with gleam_otp actors:

- `start()` / `stop()` — lifecycle
- `get()` / `set()` / `delete()` / `clear()` — basic operations
- `keys()` / `size()` — inspection
- `get_or()` / `has()` / `update()` / `pop()` — convenience functions

It's intentionally simple — the focus is on testing patterns, not cache implementation.

## Using as a Template

Copy this structure for your own projects:

```text illustration
your_app/
├── gleam.toml
├── src/
│   └── your_app.gleam
└── test/
    └── your_app_test.gleam
```

Key patterns to follow:

1. **Group related tests** in `describe` blocks
2. **Use lifecycle hooks** for shared setup/teardown
3. **Chain assertions** for readability (`match_ok() |> match_equal()`)
4. **Put `before_all`/`after_all` in the group** whose tests share the resource
5. **Clean up resources** in tests (stop caches, close connections)

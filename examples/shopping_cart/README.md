# Shopping Cart — Gherkin BDD Example

This example demonstrates **Cucumber/Gherkin-style BDD testing** with Dream Test.

## Project Structure

```text illustration
shopping_cart/
├── src/shopping_cart/
│   ├── types.gleam             # Core domain types
│   ├── cart.gleam              # Cart lifecycle and item operations
│   ├── pricing.gleam           # Subtotals, discounts, and totals
│   ├── checkout.gleam          # Checkout operations
│   ├── products.gleam          # Sample product catalog
│   └── failure_demo.gleam      # Points to the failure demo in the tests
├── features/
│   └── shopping_cart.feature   # Gherkin feature file
├── test/
│   ├── shopping_cart_test.gleam    # Test entry point
│   ├── steps/
│   │   ├── cart_state.gleam        # State that the steps pass along
│   │   ├── cart.gleam              # Cart manipulation steps
│   │   ├── discount.gleam          # Discount application steps
│   │   ├── checkout.gleam          # Checkout steps
│   │   └── assertions.gleam        # Verification steps (Then)
│   └── features/
│       ├── shopping_cart.gleam     # Inline DSL feature definition
│       └── shopping_cart_file.gleam # Loads `features/*.feature` into a TestSuite
├── gleam.toml
├── manifest.toml
└── README.md
```

## Two Approaches

This example project runs **both** the `.feature` file(s) in `features/` and the
inline DSL suite.

### 1. Gherkin Feature Files

Write features in standard `.feature` files:

#### The feature file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/shopping_cart/features/shopping_cart.feature#L1-L14"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```gherkin
@shopping @e2e
Feature: Shopping Cart
  As a customer
  I want to manage items in my shopping cart
  So that I can purchase products I need

  Background:
    Given I have an empty cart

  @happy-path
  Scenario: Adding a single item to the cart
    When I add 2 apples to the cart
    Then the cart should contain 2 items
    And the subtotal should be $3.00
```

### 2. Inline DSL

Define features directly in Gleam:

#### The inline feature <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/shopping_cart/test/features/shopping_cart.gleam#L24-L30"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```gleam
  build_with_background("Shopping Cart (inline)", registry, bg, [
    scenario("Adding a single item to the cart", [
      when("I add 2 apples to the cart"),
      then("the cart should contain 2 items"),
      and("the subtotal should be $3.00"),
    ])
      |> set_tags(["happy-path"]),
```

Both approaches share the same step definitions!

## Step Definitions

Steps are organized by domain concern in `test/steps/`:

Each scenario starts from `cart_state.initial()` and passes one `CartState` value from step to step. A `given` or `when` step returns a new `CartState`. A `then` step reads it.

### The scenario state <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/shopping_cart/test/steps/cart_state.gleam#L8-L24"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```gleam
pub type CartState {
  CartState(
    /// The cart that the steps change
    cart: Cart,
    /// What happened at checkout
    checkout: Checkout,
    /// The error of the last cart operation that failed, if any
    last_error: Option(String),
  )
}

/// What happened at checkout.
pub type Checkout {
  NotCheckedOut
  CheckedOut(result: CheckoutResult)
  CheckoutFailed(reason: String)
}
```

### Cart step registration <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/shopping_cart/test/steps/cart.gleam#L22-L40"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```gleam
pub fn register(registry: StepRegistry(CartState)) -> StepRegistry(CartState) {
  registry
  |> given("I have an empty cart", step_empty_cart)
  |> given("I add {int} {word} to the cart", step_add_product)
  |> when("I add {int} {word} to the cart", step_add_product)
  |> when("I try to add {int} {word} to the cart", step_try_add_product)
  |> when("I update the {word} quantity to {int}", step_update_quantity)
  |> when("I remove {word} from the cart", step_remove_product)
}

pub fn format_cart_error(error: CartError) -> String {
  case error {
    InvalidQuantity -> "invalid quantity"
    ProductNotFound -> "product not found"
    DiscountNotApplicable -> "discount not applicable"
    CartEmpty -> "cart empty"
    InsufficientStock -> "insufficient stock"
  }
}
```

### Cucumber Expression Placeholders

| Placeholder | Matches     | Example       |
| ----------- | ----------- | ------------- |
| `{int}`     | Integers    | `5`, `42`     |
| `{float}`   | Decimals    | `3.14`, `0.5` |
| `{string}`  | Quoted text | `"hello"`     |
| `{word}`    | Single word | `apple`       |

## Running

### Run the tests <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/scripts/examples.sh#L14-L15"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```bash
cd examples/shopping_cart
gleam test
```

## Output

While the tests run, a progress bar shows each test. Then the report shows:

#### The report <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/shopping_cart/test/outputs/readme_report.txt"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```text
Feature: Shopping Cart (inline)
  ✓ Scenario: Adding a single item to the cart
  ✓ Scenario: Adding multiple different items
  ✓ Scenario: Updating item quantity
  ✓ Scenario: Removing an item from the cart
  ✓ Scenario: Applying a percentage discount
  ✓ Scenario: Applying a fixed amount discount
  ✓ Scenario: Successful checkout
  ✓ Scenario: Cannot checkout an empty cart
  ✓ Scenario: Cannot add zero items
Feature files
  Feature: Shopping Cart
    ✓ Scenario: Adding a single item to the cart
    ✓ Scenario: Adding multiple different items
    ✓ Scenario: Updating item quantity
    ✓ Scenario: Removing an item from the cart
    ✓ Scenario: Applying a percentage discount
    ✓ Scenario: Applying a fixed amount discount
    ✓ Scenario: Successful checkout
    ✓ Scenario: Cannot checkout an empty cart
    ✓ Scenario: Cannot add zero items

Summary: 18 run, 0 failed, 18 passed in 0ms
```

In a real run, a test that takes 1 ms or more shows its time after its name, as in `(3ms)`, and the summary line shows the time of the run. `test/readme_output.gleam` checks this report: it runs the two features, sets every time to 0, and compares the report with the block above. `gleam run -m readme_output` runs it.

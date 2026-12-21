import dream_test/gherkin/feature.{
  type InlineScenario, given, scenario, set_tags, then, when,
}

pub fn smoke_scenario() -> InlineScenario {
  scenario("Adding items", [
    given("the cart is empty"),
    when("I add 3 items"),
    then("the cart should have 3 items"),
  ])
  |> set_tags(["smoke"])
}

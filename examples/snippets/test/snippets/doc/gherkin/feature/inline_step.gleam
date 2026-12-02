import dream_test/gherkin/feature.{type InlineStep, InlineStep}
import dream_test/gherkin/types.{When}

pub fn add_items_step() -> InlineStep {
  InlineStep(keyword: When, text: "I add 3 items")
}

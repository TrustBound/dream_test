import dream_test/internal/reporters/hook_failures.{format}
import dream_test/types.{BeforeAllHook, SetupStopped}

pub fn stopped_setup_section() -> String {
  format([
    SetupStopped(setup: BeforeAllHook, path: ["root"], reason: "Boom", not_run: [
      ["root", "b"],
      ["root", "c"],
    ]),
  ])
  // -> "Setup and teardown failures:\n  before_all in \"root\" stopped: the process that keeps its setup alive exited with Boom.\n    These tests had not started and were not run:\n      root > b\n      root > c\n"
}

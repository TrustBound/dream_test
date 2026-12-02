import dream_test/types.{type HookFailure, AfterAllHook, TeardownFailed}

pub fn drop_schema_failure() -> HookFailure {
  TeardownFailed(
    hook: AfterAllHook,
    path: ["Database"],
    message: "could not drop the test schema",
  )
}

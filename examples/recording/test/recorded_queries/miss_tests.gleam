//// A query with no recording, for the guide "Test database code with
//// recorded queries". It fails on purpose, so the main run does not run
//// it: `outputs_tests` runs it and compares its report.

import app/tasks.{create_share_token}
import dream_postgres/recorder.{Playback}
import dream_test/context.{setup}
import dream_test/matchers.{build_failure, succeed}
import dream_test/suite.{type TestSuite}
import dream_test/unit_context.{describe, it}
import recorded_queries/database_setup.{
  type Database, describe_query_error, start_database, stop_database,
}

pub fn tests() -> TestSuite {
  describe(
    "Tasks",
    setup(fn() { start_database(Playback, "tasks") }, teardown: stop_database),
    [
      it("finds the share token of task 42", fn(database: Database) {
        // Act
        let actual_value = create_share_token(42, database.connection)

        // Assert
        case actual_value {
          Ok(_token) -> Ok(succeed())
          Error(error) -> Ok(build_failure(describe_query_error(error)))
        }
      }),
    ],
  )
}

//// The task suite of the guide "Test database code with recorded
//// queries". The tests share one table, so the run gives this suite
//// `max_concurrency: 1`.

import app/tasks.{
  NoSuchTask, Task, add_task, create_share_token, load_open_tasks,
  set_tasks_complete,
}
import dream_postgres_client.{TransactionRolledBack}
import dream_test/context.{setup}
import dream_test/matchers.{
  contain, match_absence, match_equal, match_ok, require_match, should,
}
import dream_test/suite.{type TestSuite}
import dream_test/unit_context.{describe, it}
import gleam/list.{contains}
import gleam/result.{map, map_error, try}
import gleam/string.{inspect, is_empty}
import recorded_queries/database_setup.{
  type Database, recorder_mode, start_database, stop_database,
}

pub fn tests() -> TestSuite {
  describe("Tasks", setup(start_task_database, teardown: stop_database), [
    it("lists a new task as open", fn(database: Database) {
      // Arrange
      use id <- try(add(database, "Buy milk"))

      // Act
      let actual_value = load_open_tasks(database.connection)

      // Assert
      actual_value
      |> should
      |> match_ok()
      |> contain(Task(id, "Buy milk"))
      |> require_match("the new task should be open")
    }),
    it("completes tasks in one transaction", fn(database: Database) {
      // Arrange
      use rent <- try(add(database, "Pay rent"))
      use bank <- try(add(database, "Call the bank"))
      use Nil <- try(
        set_tasks_complete([rent, bank], database.connection)
        |> map_error(inspect),
      )

      // Act
      let actual_value = load_open_tasks(database.connection)

      // Assert
      actual_value
      |> should
      |> match_ok()
      |> match_absence(Task(rent, "Pay rent"))
      |> match_absence(Task(bank, "Call the bank"))
      |> require_match("both tasks should be done")
    }),
    it("rolls back when one task does not exist", fn(database: Database) {
      // Arrange
      use flights <- try(add(database, "Book flights"))
      let completed = set_tasks_complete([flights, 999], database.connection)
      use open <- try(
        load_open_tasks(database.connection) |> map_error(inspect),
      )

      // Act
      let actual_value = #(
        completed,
        contains(open, Task(flights, "Book flights")),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(#(Error(TransactionRolledBack(NoSuchTask(999))), True))
      |> require_match("the transaction should roll back, and keep the task")
    }),
    it("gives the share token of a task", fn(database: Database) {
      // Arrange
      use id <- try(add(database, "Plan the party"))
      // Playback gives "[hidden]": the recorder never wrote the token

      // Act
      let actual_value =
        create_share_token(id, database.connection)
        |> map(is_empty)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(False))
      |> require_match("the task should have a share token")
    }),
  ])
}

fn start_task_database() -> Result(Database, String) {
  use mode <- try(recorder_mode())
  start_database(mode, "tasks")
}

fn add(database: Database, title: String) -> Result(Int, String) {
  add_task(title, database.connection) |> map_error(inspect)
}

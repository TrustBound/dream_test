//// The task suite of the guide "Test database code with recorded
//// queries". The tests share one table, so the run gives this suite
//// `max_concurrency: 1`.

import app/tasks.{
  NoSuchTask, Task, add_task, complete_tasks, open_tasks, share_token,
}
import dream_postgres_client.{TransactionRolledBack}
import dream_test/context.{setup}
import dream_test/matchers.{
  be_equal, be_ok, contain, not_contain, or_fail_with, should,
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
      use id <- try(add(database, "Buy milk"))
      open_tasks(database.db)
      |> should
      |> be_ok()
      |> contain(Task(id, "Buy milk"))
      |> or_fail_with("the new task should be open")
    }),
    it("completes tasks in one transaction", fn(database: Database) {
      use rent <- try(add(database, "Pay rent"))
      use bank <- try(add(database, "Call the bank"))
      use Nil <- try(
        complete_tasks(database.db, [rent, bank])
        |> map_error(inspect),
      )
      open_tasks(database.db)
      |> should
      |> be_ok()
      |> not_contain(Task(rent, "Pay rent"))
      |> not_contain(Task(bank, "Call the bank"))
      |> or_fail_with("both tasks should be done")
    }),
    it("rolls back when one task does not exist", fn(database: Database) {
      use flights <- try(add(database, "Book flights"))
      let completed = complete_tasks(database.db, [flights, 999])
      use open <- try(open_tasks(database.db) |> map_error(inspect))
      #(completed, contains(open, Task(flights, "Book flights")))
      |> should
      |> be_equal(#(Error(TransactionRolledBack(NoSuchTask(999))), True))
      |> or_fail_with("the transaction should roll back, and keep the task")
    }),
    it("gives the share token of a task", fn(database: Database) {
      use id <- try(add(database, "Plan the party"))
      // Playback gives "[hidden]": the recorder never wrote the token
      share_token(database.db, id)
      |> map(is_empty)
      |> should
      |> be_equal(Ok(False))
      |> or_fail_with("the task should have a share token")
    }),
  ])
}

fn start_task_database() -> Result(Database, String) {
  use mode <- try(recorder_mode())
  start_database(mode, "tasks")
}

fn add(database: Database, title: String) -> Result(Int, String) {
  add_task(database.db, title) |> map_error(inspect)
}

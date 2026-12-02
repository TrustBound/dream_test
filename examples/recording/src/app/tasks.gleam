//// A to-do list in PostgreSQL: the code under test of the guide "Test
//// database code with recorded queries". Each function takes the
//// connection as its first parameter, so a test can give it a recorded
//// connection.

import dream_postgres_client.{
  type Connection, type QueryError, type TransactionError, PostgresqlError,
  execute, parameter, query, returning, text,
}
import gleam/dynamic/decode.{at, field, string, success}
import gleam/list.{try_each}
import gleam/result.{map, try}

pub type Task {
  Task(id: Int, title: String)
}

pub type CompleteError {
  NoSuchTask(id: Int)
  CompleteFailed(error: QueryError)
}

/// Adds a task, and gives its id.
pub fn add_task(db: Connection, title: String) -> Result(Int, QueryError) {
  query("INSERT INTO tasks (title) VALUES ($1) RETURNING id")
  |> parameter(text(title))
  |> returning(at([0], decode.int))
  |> execute(db)
  |> map(fn(returned) { returned.rows })
  |> try(first_row)
}

/// The tasks that are not done, oldest first.
pub fn open_tasks(db: Connection) -> Result(List(Task), QueryError) {
  query("SELECT id, title FROM tasks WHERE NOT done ORDER BY id")
  |> returning({
    use id <- field(0, decode.int)
    use title <- field(1, string)
    success(Task(id:, title:))
  })
  |> execute(db)
  |> map(fn(returned) { returned.rows })
}

/// Marks all the tasks as done, or none of them: when one id has no task,
/// the transaction rolls back.
pub fn complete_tasks(
  db: Connection,
  ids: List(Int),
) -> Result(Nil, TransactionError(CompleteError)) {
  use transaction <- dream_postgres_client.transaction(db)
  try_each(ids, fn(id) { complete_task(transaction, id) })
}

fn complete_task(db: Connection, id: Int) -> Result(Nil, CompleteError) {
  let updated =
    query("UPDATE tasks SET done = true WHERE id = $1")
    |> parameter(dream_postgres_client.int(id))
    |> execute(db)
  case updated {
    Ok(returned) if returned.count == 1 -> Ok(Nil)
    Ok(_) -> Error(NoSuchTask(id))
    Error(error) -> Error(CompleteFailed(error))
  }
}

/// The secret token of the share link of a task.
pub fn share_token(db: Connection, id: Int) -> Result(String, QueryError) {
  query("SELECT share_token FROM tasks WHERE id = $1")
  |> parameter(dream_postgres_client.int(id))
  |> returning(at([0], string))
  |> execute(db)
  |> map(fn(returned) { returned.rows })
  |> try(first_row)
}

// No row is an error here, so a test sees it.
fn first_row(rows: List(a)) -> Result(a, QueryError) {
  case rows {
    [row, ..] -> Ok(row)
    [] -> Error(PostgresqlError("P0002", "no_data_found", "No row"))
  }
}

//// A to-do list in PostgreSQL: the code under test of the guide "Test
//// database code with recorded queries". Each function takes the
//// connection as its last parameter, so a test can give it a recorded
//// connection.

import dream_postgres_client.{
  type Connection, type QueryError, type TransactionError, PostgresqlError,
  execute, parameter, query, returning, text,
}
import gleam/dynamic/decode.{at, field, string, success}
import gleam/list.{try_each}
import gleam/result.{map, try}

/// An open item in the task list.
pub type Task {
  /// A saved task identified by its database key.
  Task(id: Int, title: String)
}

/// Why a task could not be marked complete.
pub type CompleteError {
  /// No task had the requested identifier.
  NoSuchTask(id: Int)
  /// The database rejected the update.
  CompleteFailed(error: QueryError)
}

/// Adds a task, and gives its id.
///
/// ## Example
///
/// ```gleam
/// import dream_postgres_client.{type Connection}
/// import app/tasks.{add_task}
///
/// pub fn demonstrate(database: Connection) {
///   add_task("Send report", database)
/// }
/// ```
pub fn add_task(
  title: String,
  database: Connection,
) -> Result(Int, QueryError) {
  query("INSERT INTO tasks (title) VALUES ($1) RETURNING id")
  |> parameter(text(title))
  |> returning(at([0], decode.int))
  |> execute(database)
  |> map(fn(returned) { returned.rows })
  |> try(get_first_row)
}

/// The tasks that are not done, oldest first.
///
/// ## Example
///
/// ```gleam
/// import dream_postgres_client.{type Connection}
/// import app/tasks.{load_open_tasks}
///
/// pub fn demonstrate(database: Connection) {
///   load_open_tasks(database)
/// }
/// ```
pub fn load_open_tasks(database: Connection) -> Result(List(Task), QueryError) {
  query("SELECT id, title FROM tasks WHERE NOT done ORDER BY id")
  |> returning({
    use id <- field(0, decode.int)
    use title <- field(1, string)
    success(Task(id:, title:))
  })
  |> execute(database)
  |> map(fn(returned) { returned.rows })
}

/// Marks all the tasks as done, or none of them: when one id has no task,
/// the transaction rolls back.
///
/// ## Example
///
/// ```gleam
/// import dream_postgres_client.{type Connection}
/// import app/tasks.{set_tasks_complete}
///
/// pub fn demonstrate(database: Connection) {
///   set_tasks_complete([1, 2], database)
/// }
/// ```
pub fn set_tasks_complete(
  ids: List(Int),
  database: Connection,
) -> Result(Nil, TransactionError(CompleteError)) {
  use transaction <- dream_postgres_client.transaction(database)
  try_each(ids, fn(id) { set_task_complete(id, transaction) })
}

/// The secret token of the share link of a task.
///
/// ## Example
///
/// ```gleam
/// import dream_postgres_client.{type Connection}
/// import app/tasks.{create_share_token}
///
/// pub fn demonstrate(database: Connection) {
///   create_share_token(1, database)
/// }
/// ```
pub fn create_share_token(
  id: Int,
  database: Connection,
) -> Result(String, QueryError) {
  query("SELECT share_token FROM tasks WHERE id = $1")
  |> parameter(dream_postgres_client.int(id))
  |> returning(at([0], string))
  |> execute(database)
  |> map(fn(returned) { returned.rows })
  |> try(get_first_row)
}

fn set_task_complete(
  id: Int,
  database: Connection,
) -> Result(Nil, CompleteError) {
  case
    query("UPDATE tasks SET done = true WHERE id = $1")
    |> parameter(dream_postgres_client.int(id))
    |> execute(database)
  {
    Ok(returned) if returned.count == 1 -> Ok(Nil)
    Ok(_) -> Error(NoSuchTask(id))
    Error(error) -> Error(CompleteFailed(error))
  }
}

// No row is an error here, so a test sees it.
fn get_first_row(rows: List(a)) -> Result(a, QueryError) {
  case rows {
    [row, ..] -> Ok(row)
    [] -> Error(PostgresqlError("P0002", "no_data_found", "No row"))
  }
}

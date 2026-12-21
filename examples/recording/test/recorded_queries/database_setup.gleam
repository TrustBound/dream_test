//// The setup and the teardown of the database suites: a recorder, and a
//// connection from it.

import dream_postgres/client.{parse_config}
import dream_postgres/recorder
import dream_postgres/recording.{
  type RecordedQuery, type RecordedResult, Returned, Text, Tuple,
}
import dream_postgres_client.{type Connection, type QueryError, execute}
import envoy.{get}
import gleam/erlang/process.{new_name}
import gleam/list.{map, try_each}
import gleam/result
import gleam/string.{inspect, starts_with}

/// What each database test gets: the connection, and the recorder that
/// made it.
pub type Database {
  Database(connection: Connection, recorder: recorder.Recorder)
}

/// The database of `make db-up`. Only a record run connects to it.
const database_url = "postgresql://dream:dream@localhost:5438/recording"

/// `RECORDER_MODE=record gleam test` records. With no `RECORDER_MODE`,
/// the tests play back, so CI needs no database.
pub fn recorder_mode() -> Result(recorder.Mode, String) {
  case get("RECORDER_MODE") {
    Ok(text) -> recorder.parse_mode(text)
    Error(Nil) -> Ok(recorder.Playback)
  }
}

/// Starts a recorder that keeps the queries in
/// `test/recordings/queries/<name>.json`, connects, and makes the schema.
pub fn start_database(
  mode: recorder.Mode,
  name: String,
) -> Result(Database, String) {
  use recorder <- result.try(
    recorder.new()
    |> recorder.directory("test/recordings/queries")
    |> recorder.name(name)
    |> recorder.mode(mode)
    |> recorder.result_transformer(hide_share_tokens)
    |> recorder.start(),
  )
  use config <- result.try(
    parse_config(new_name("recorded_queries"), database_url)
    |> result.map_error(inspect),
  )
  // In playback mode, nothing connects to the database
  use database <- result.try(
    recorder.connect(recorder, config) |> result.map_error(inspect),
  )
  use Nil <- result.try(create_schema(database))
  Ok(Database(connection: database, recorder:))
}

pub fn stop_database(database: Database) -> Result(Nil, String) {
  recorder.stop(database.recorder)
}

/// The text of the `RecorderError` of a query that the recorder failed,
/// or the query error of the database.
pub fn describe_query_error(error: QueryError) -> String {
  case recorder.error(error) {
    Ok(recorder_error) -> recorder.describe_error(recorder_error)
    Error(Nil) -> inspect(error)
  }
}

// The schema queries go through the recorder too, so playback answers
// them from the file.
fn create_schema(connection: Connection) -> Result(Nil, String) {
  [
    "DROP TABLE IF EXISTS tasks",
    "CREATE TABLE tasks (id serial PRIMARY KEY, title text NOT NULL, done boolean NOT NULL DEFAULT false, share_token text NOT NULL DEFAULT md5(random()::text))",
  ]
  |> try_each(fn(sql) {
    dream_postgres_client.query(sql)
    |> execute(connection)
    |> result.map_error(describe_query_error)
  })
}

/// Runs in record mode only, before the recorder writes a result: the
/// file never holds a share token.
fn hide_share_tokens(
  query: RecordedQuery,
  result: RecordedResult,
) -> RecordedResult {
  case starts_with(query.sql, "SELECT share_token"), result {
    True, Returned(count:, rows:) ->
      Returned(count:, rows: map(rows, fn(_row) { Tuple([Text("[hidden]")]) }))
    _, _ -> result
  }
}

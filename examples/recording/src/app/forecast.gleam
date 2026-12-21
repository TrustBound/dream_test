//// A client for a weather API: the code under test of the guide "Test HTTP
//// calls with recordings". Each function takes the base request of the
//// API as a parameter, so a test can give it a request with a recorder.

import dream_http_client/client.{
  type ClientRequest, RequestError, ResponseError, path, send, stream_yielder,
  transport_error_to_string,
}
import gleam/bit_array.{concat}
import gleam/bytes_tree.{to_bit_array}
import gleam/dynamic/decode.{at, field, success}
import gleam/int
import gleam/json.{parse, parse_bits}
import gleam/list.{filter, map, try_map}
import gleam/result.{all, map_error, replace_error, try}
import gleam/string.{inspect, split}
import gleam/yielder.{to_list}

/// The weather data returned for a city.
pub type Forecast {
  /// The city's high and low temperatures with a short description.
  Forecast(city: String, high: Int, low: Int, summary: String)
}

/// Why the client could not provide a weather report.
pub type ForecastError {
  /// The weather service could not find this city.
  UnknownCity(city: String)
  /// The request failed before a usable response arrived.
  RequestFailed(reason: String)
  /// The response did not contain a decodable forecast or alert.
  BadBody(reason: String)
}

/// The forecast of a city, from `GET /v1/forecast/<city>`.
///
/// ## Example
///
/// ```gleam
/// import dream_http_client/client.{type ClientRequest}
/// import app/forecast.{forecast}
///
/// pub fn demonstrate(api: ClientRequest) {
///   forecast(api, "oslo")
/// }
/// ```
pub fn forecast(
  api: ClientRequest,
  city: String,
) -> Result(Forecast, ForecastError) {
  case api |> path("/v1/forecast/" <> city) |> send() {
    Ok(response) -> parse_forecast(response.body)
    Error(ResponseError(response:)) if response.status == 404 ->
      Error(UnknownCity(city))
    Error(ResponseError(response:)) ->
      Error(RequestFailed("HTTP " <> int.to_string(response.status)))
    Error(RequestError(error:)) ->
      Error(RequestFailed(transport_error_to_string(error)))
  }
}

/// The message of each alert in the feed at `GET /stream/json`, which
/// sends one JSON object for each line, as the alerts happen.
///
/// ## Example
///
/// ```gleam
/// import dream_http_client/client.{type ClientRequest}
/// import app/forecast.{load_alert_messages}
///
/// pub fn demonstrate(api: ClientRequest) {
///   load_alert_messages(api)
/// }
/// ```
pub fn load_alert_messages(api: ClientRequest) -> Result(List(String), String) {
  use chunks <- try(
    api
    |> path("/stream/json")
    |> stream_yielder()
    |> to_list()
    |> all()
    |> map_error(inspect),
  )
  // A line can arrive in two chunks, so join the chunks before the split
  use text <- try(
    chunks
    |> map(to_bit_array)
    |> concat
    |> bit_array.to_string
    |> replace_error("The feed is not UTF-8 text"),
  )
  text
  |> split("\n")
  |> filter(fn(line) { line != "" })
  |> try_map(fn(line) {
    parse(line, at(["message"], decode.string))
    |> map_error(inspect)
  })
}

fn parse_forecast(body: BitArray) -> Result(Forecast, ForecastError) {
  let decoder = {
    use city <- field("city", decode.string)
    use high <- field("high", decode.int)
    use low <- field("low", decode.int)
    use summary <- field("summary", decode.string)
    success(Forecast(city:, high:, low:, summary:))
  }
  parse_bits(body, decoder)
  |> map_error(fn(error) { BadBody(inspect(error)) })
}

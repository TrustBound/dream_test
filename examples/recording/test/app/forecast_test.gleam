//// The forecast suite of the guide "Test HTTP calls with recordings".

import app/forecast.{Forecast, UnknownCity, forecast}
import dream_mock_server/config.{Exact, MockRoute, Prefix}
import dream_mock_server/server.{start_with_config}
import dream_test/context.{setup}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit_context.{describe, it}
import gleam/http.{Get}
import gleam/option.{None, Some}
import gleam/result.{try}
import recorded_http/api_setup.{type Api, recorder_mode, start_api, stop_api}

/// The port of the weather API in the tests. The recordings hold it, so
/// playback must use the same port.
const weather_port = 19_801

pub fn tests() -> TestSuite {
  describe("Forecast", setup(start_weather_api, teardown: stop_api), [
    it("gives the forecast for Oslo", fn(api: Api) {
      // Act
      let actual_value = forecast(api.base, "oslo")

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(Forecast("Oslo", high: 4, low: -2, summary: "Snow")))
      |> require_match("the forecast for Oslo should be snow")
    }),
    it("gives the forecast for Lisbon", fn(api: Api) {
      // Act
      let actual_value = forecast(api.base, "lisbon")

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(Forecast("Lisbon", high: 19, low: 12, summary: "Sun")))
      |> require_match("the forecast for Lisbon should be sun")
    }),
    it("reports a city that the API does not know", fn(api: Api) {
      // Act
      let actual_value = forecast(api.base, "atlantis")

      // Assert
      actual_value
      |> should
      |> match_equal(Error(UnknownCity("atlantis")))
      |> require_match("Atlantis should be unknown")
    }),
  ])
}

fn start_weather_api() -> Result(Api, String) {
  use mode <- try(recorder_mode())
  start_api(mode, weather_port, start_mock_weather_api)
}

/// The mock server that stands in for the weather API in a record run.
fn start_mock_weather_api(port: Int) {
  start_with_config(port, [
    MockRoute(
      path: "/v1/forecast/oslo",
      path_match: Exact,
      method: Some(Get),
      status: 200,
      body: "{\"city\":\"Oslo\",\"high\":4,\"low\":-2,\"summary\":\"Snow\"}",
    ),
    MockRoute(
      path: "/v1/forecast/lisbon",
      path_match: Exact,
      method: Some(Get),
      status: 200,
      body: "{\"city\":\"Lisbon\",\"high\":19,\"low\":12,\"summary\":\"Sun\"}",
    ),
    MockRoute(
      path: "/v1/forecast/",
      path_match: Prefix,
      method: None,
      status: 404,
      body: "{\"error\":\"unknown city\"}",
    ),
  ])
}

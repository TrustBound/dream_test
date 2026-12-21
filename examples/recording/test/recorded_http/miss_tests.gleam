//// Tests with no recording, for the guide "Test HTTP calls with
//// recordings". They fail on purpose, so the main run does not run them:
//// `outputs_tests` runs them and compares their report.

import app/forecast.{type Forecast, type ForecastError, RequestFailed, forecast}
import dream_http_client/client.{port}
import dream_http_client/recorder.{Playback}
import dream_mock_server/server.{start}
import dream_test/context.{setup}
import dream_test/matchers.{build_failure, succeed}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type AssertionResult}
import dream_test/unit_context.{describe, it}
import gleam/string.{inspect}
import recorded_http/api_setup.{type Api, start_api, stop_api}

pub fn tests() -> TestSuite {
  describe(
    "Forecast",
    setup(fn() { start_api(Playback, 19_801, start) }, teardown: stop_api),
    [
      it("gives the forecast for Bergen", fn(api: Api) {
        // Act
        let actual_value = forecast(api.base, "bergen")

        // Assert
        actual_value |> have_forecast
      }),
      it("gives the forecast for Oslo on another port", fn(api: Api) {
        // Act
        let actual_value = forecast(api.base |> port(19_802), "oslo")

        // Assert
        actual_value |> have_forecast
      }),
    ],
  )
}

// The failure message is the text of the error, so the report shows each
// line of a miss
fn have_forecast(
  result: Result(Forecast, ForecastError),
) -> Result(AssertionResult, String) {
  case result {
    Ok(_forecast) -> Ok(succeed())
    Error(RequestFailed(reason:)) -> Ok(build_failure(reason))
    Error(error) -> Ok(build_failure(inspect(error)))
  }
}

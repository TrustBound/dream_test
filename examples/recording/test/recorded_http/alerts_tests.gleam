//// The streaming suite of the guide "Test HTTP calls with recordings".

import app/forecast.{load_alert_messages}
import dream_mock_server/server.{start}
import dream_test/context.{setup}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit_context.{describe, it}
import gleam/result.{try}
import recorded_http/api_setup.{type Api, recorder_mode, start_api, stop_api}

const alerts_port = 19_802

pub fn tests() -> TestSuite {
  describe("Alert feed", setup(start_alert_feed, teardown: stop_api), [
    it("reads the message of each alert", fn(api: Api) {
      // Act
      let actual_value = load_alert_messages(api.base)

      // Assert
      actual_value
      |> should
      |> match_equal(
        Ok([
          "JSON event 1", "JSON event 2", "JSON event 3", "JSON event 4",
          "JSON event 5",
        ]),
      )
      |> require_match("the feed should give five alerts in order")
    }),
  ])
}

// The built-in endpoints of the mock server include /stream/json, which
// sends five JSON lines, one every 200 ms.
fn start_alert_feed() -> Result(Api, String) {
  use mode <- try(recorder_mode())
  start_api(mode, alerts_port, start)
}

import app/cart.{total}
import dream_test/coverage.{finish, new, set_lcov_path, start}
import gleam/int.{to_string}
import gleam/io.{println}
import gleam/list.{each}

pub fn main() -> Nil {
  let config =
    new()
    |> set_lcov_path("build/coverage/servers/app.info")
  let assert Ok(session) = start(config)
  serve_requests([[10, 20], [5]])
  let assert Ok(_) = finish(session)
  Nil
}

fn serve_requests(requests: List(List(Int))) -> Nil {
  each(requests, fn(prices) {
    println("Cart total: " <> to_string(total(prices)))
  })
}

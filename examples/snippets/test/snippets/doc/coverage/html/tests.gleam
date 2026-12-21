import dream_test/coverage.{new, set_html_file, set_html_path}
import dream_test/matchers.{match_equal, match_snapshot, require_match, should}
import dream_test/unit.{describe, it}
import snippets/doc/coverage/html/combined.{combined_page}
import snippets/doc/coverage/html/index.{index_page}
import snippets/doc/coverage/html/module.{write_html_pages}
import snippets/doc/coverage/html/module_import_style.{page_of_cart_file}
import snippets/doc/coverage/html/page_path.{page_path_with_space}
import snippets/doc/coverage/html/source_page.{source_page_of_file}

pub fn tests() {
  describe("Doc examples: coverage/html", [
    it("write_html_pages gives the documented result", fn() {
      // Act
      let result = write_html_pages()

      // Assert
      result
      |> should
      |> match_equal(
        new()
        |> set_html_path("build/coverage/html")
        |> set_html_file("build/coverage/all.html"),
      )
      |> require_match(
        "expected write_html_pages to give the documented result",
      )
    }),
    it("page_of_cart_file gives the documented result", fn() {
      // Act
      let result = page_of_cart_file()

      // Assert
      result
      |> should
      |> match_equal("files/src/app/cart.gleam.html")
      |> require_match(
        "expected page_of_cart_file to give the documented result",
      )
    }),
    it("index_page gives the page in its snapshot", fn() {
      // Act
      let page = index_page()

      // Assert
      page
      |> should
      |> match_snapshot("./test/snapshots/doc_coverage_html_index_page.snap")
      |> require_match(
        "expected index_page to give the page in doc_coverage_html_index_page.snap",
      )
    }),
    it("combined_page gives the page in its snapshot", fn() {
      // Act
      let page = combined_page()

      // Assert
      page
      |> should
      |> match_snapshot("./test/snapshots/doc_coverage_html_combined_page.snap")
      |> require_match(
        "expected combined_page to give the page in doc_coverage_html_combined_page.snap",
      )
    }),
    it("source_page_of_file gives the page in its snapshot", fn() {
      // Act
      let page = source_page_of_file()

      // Assert
      page
      |> should
      |> match_snapshot(
        "./test/snapshots/doc_coverage_html_source_page_of_file.snap",
      )
      |> require_match(
        "expected source_page_of_file to give the page in doc_coverage_html_source_page_of_file.snap",
      )
    }),
    it("page_path_with_space gives the documented result", fn() {
      // Act
      let result = page_path_with_space()

      // Assert
      result
      |> should
      |> match_equal("files/src/app/my~20cart.gleam.html")
      |> require_match(
        "expected page_path_with_space to give the documented result",
      )
    }),
  ])
}

import dream_test/file.{NotFound, read}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{new, run, silent}
import dream_test/unit.{describe, it}
import snippets/guides/hooks_user_files.{alice_file}

pub fn tests() {
  describe("The user file hooks", [
    it("remove the file after the last test", fn() {
      // Arrange
      let suite = hooks_user_files.tests()

      // Act
      new([suite])
      |> silent()
      |> run()
      let after_the_run = read(alice_file)

      // Assert
      after_the_run
      |> should
      |> match_equal(Error(NotFound(alice_file)))
      |> require_match("after_all should delete the file")
    }),
  ])
}

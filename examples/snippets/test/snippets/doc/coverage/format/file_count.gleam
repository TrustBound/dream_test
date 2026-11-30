import dream_test/internal/coverage/format

pub fn two_files() -> String {
  format.file_count(2)
  // -> "2 files"
}

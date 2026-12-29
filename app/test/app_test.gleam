import gleam/string
import gleeunit

pub fn main() -> Nil {
  gleeunit.main()
}

pub fn convert_to_uppercase_test() {
  assert convert_to_uppercase("hello") == "HELLO"
}

fn convert_to_uppercase(input: String) -> String {
  string.uppercase(input)
}

// gleeunit test functions end in `_test`
pub fn hello_world_test() {
  let name = "Joe"
  let greeting = "Hello, " <> name <> "!"

  assert greeting == "Hello, Joe!"
}

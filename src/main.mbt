///|
async fn main {
  try {
    match @platform.args() {
      [] | ["build"] => generate()
      ["preview"] => preview()
      _ => {
        @platform.print_stderr("Usage: moon run src -- [build|preview]\n")
        @platform.exit(1)
      }
    }
  } catch {
    CompileError(message) => {
      @platform.print_stderr("\{message}\n")
      @platform.exit(1)
    }
    error => {
      @platform.print_stderr("\{error}\n")
      @platform.exit(1)
    }
  }
}

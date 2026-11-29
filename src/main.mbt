///|
async fn main {
  try {
    match @platform.args() {
      [] | ["build"] => generate()
      _ => {
        @platform.print_stderr("Usage: moon run src -- [build]\n")
        @platform.exit(1)
      }
    }
  } catch {
    CompileError(message) | RouteError(message) => {
      @platform.print_stderr("\{message}\n")
      @platform.exit(1)
    }
    error => {
      @platform.print_stderr("\{error}\n")
      @platform.exit(1)
    }
  }
}

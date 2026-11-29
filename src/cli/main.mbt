///|
async fn main {
  let output_root = "dist"
  try {
    match @platform.args() {
      [] | ["build"] => {
        let stylesheet = @fs.read_binary("src/style.css")
        @ssg.build("contents", output_root, stylesheet)
      }
      ["preview"] => preview(output_root)
      _ => {
        @platform.print_stderr("Usage: moon run src/cli -- [build|preview]\n")
        @platform.exit(1)
      }
    }
  } catch {
    error => {
      let message = match error {
        @ssg.CompileError(message) | @ssg.RouteError(message) => message
        _ => "\{error}"
      }
      @platform.print_stderr("\{message}\n")
      @platform.exit(1)
    }
  }
}

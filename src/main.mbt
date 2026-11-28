///|
async fn main {
  generate() catch {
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

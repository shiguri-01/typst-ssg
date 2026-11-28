///|
fn preview_file(path : StringView) -> String? raise {
  match path {
    "/" | "/index.html" => Some("dist/index.html")
    "/style.css" => Some("dist/style.css")
    ['/', .. article] if article.has_prefix("articles/") => {
      // Match URLs against directory entries so request paths never become filesystem paths.
      for entry in @platform.read_dir_entries("dist/articles") {
        if entry.name.has_suffix(".html") && article == article_url(entry.name) {
          return Some(@platform.join("dist/articles", entry.name))
        }
      }
      None
    }
    _ => None
  }
}

///|
fn preview_body(path : StringView) -> Bytes? raise {
  try {
    guard preview_file(path) is Some(file) else { return None }
    guard @platform.lstat_kind(file) is File else { return None }
    Some(@platform.read_file(file))
  } catch {
    @platform.IoError(NotFound, _) => None
    error => raise error
  }
}

///|
async fn preview() -> Unit {
  let address = "127.0.0.1:8000"
  let server = @http.Server(@socket.Addr::parse(address), reuse_addr=true)
  println("http://\{address}/")
  @platform.flush_stdout()
  server.run_forever(allow_failure=true, (request, _, conn) => {
    if request.meth is (Get | Head) {
      let path = match request.path.split_once("?") {
        Some((path, _)) => path
        None => request.path[:]
      }
      match preview_body(path) {
        Some(body) => {
          let content_type = if path == "/style.css" {
            "text/css; charset=utf-8"
          } else {
            "text/html; charset=utf-8"
          }
          conn.send_response(200, "OK", extra_headers={
            "Content-Type": content_type,
            "Content-Length": body.length().to_string(),
          })
          if request.meth is Get {
            conn.write(body)
          }
        }
        None =>
          conn.send_response(404, "Not Found", extra_headers={
            "Content-Length": "0",
          })
      }
    } else {
      conn.send_response(405, "Method Not Allowed", extra_headers={
        "Allow": "GET, HEAD",
        "Content-Length": "0",
      })
    }
    conn.end_response()
  })
}

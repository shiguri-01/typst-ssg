///|
async fn preview_file(root : String, path : StringView) -> String? {
  guard @site_path.file_kind(root) is Some(Directory) else { return None }
  match path {
    "/" => Some(@platform.join(root, "index.html"))
    "/style.css" => Some(@platform.join(root, "style.css"))
    ['/', .. segments, '/'] => {
      let mut dir = root
      // Match encoded URL segments against entries, never use request text as a file path.
      for segment in segments.split("/") {
        let names = @fs.readdir(dir)
        guard names
          .iter()
          .find_first(name => segment == @site_path.encode_url_component(name))
          is Some(name) else {
          return None
        }
        let child = @platform.join(dir, name)
        guard @site_path.file_kind(child) is Some(Directory) else {
          return None
        }
        dir = child
      }
      Some(@platform.join(dir, "index.html"))
    }
    _ => None
  }
}

///|
async fn preview_body(root : String, path : StringView) -> Bytes? {
  try {
    guard preview_file(root, path) is Some(file) else { return None }
    guard @site_path.file_kind(file) is Some(Regular) else { return None }
    Some(@fs.read_binary(file))
  } catch {
    @os_error.OsError(NotFound, ..) => None
    error => raise error
  }
}

///|
async fn serve_preview(server : @http.Server, root : String) -> Unit {
  server.run_forever((request, conn) => {
    guard request.meth is (Get | Head) else {
      conn.send_response(405, "Method Not Allowed", extra_headers={
        "Allow": "GET, HEAD",
        "Content-Length": "0",
      })
      return
    }
    let path = match request.path.split_once("?") {
      Some((path, _)) => path
      None => request.path[:]
    }
    guard preview_body(root, path) is Some(body) else {
      conn.send_response(404, "Not Found", extra_headers={
        "Content-Length": "0",
      })
      return
    }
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
  })
}

///|
async fn preview(root : String) -> Unit {
  let address = "127.0.0.1:8000"
  let server = @http.Server(@socket.Addr::parse(address), reuse_addr=true)
  defer server.close()
  println("http://\{address}/")
  @platform.flush_stdout()
  serve_preview(server, root)
}

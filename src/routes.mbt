///|
priv suberror RouteError {
  RouteError(String)
}

///|
priv struct Route {
  source : String
  segments : Array[String]
  layouts : Array[String]
}

///|
fn Route::url(self : Route) -> String {
  match self.segments {
    [] => "/"
    segments => "/\{segments.map(encode_url_component).join("/")}/"
  }
}

///|
fn Route::output_dir(self : Route, root : String) -> String {
  self.segments.fold(init=root, @platform.join)
}

///|
async fn file_kind(path : String) -> @fs.FileKind? {
  Some(@fs.kind(path, follow_symlink=false)) catch {
    @os_error.OsError(NotFound, ..) => None
    error => raise error
  }
}

///|
async fn discover_routes(root : String) -> Array[Route] {
  let routes = []
  scan_routes(root, [], [], routes)
  validate_routes(routes)
  routes
}

///|
fn validate_routes(routes : ArrayView[Route]) -> Unit raise RouteError {
  let pages : Map[String, String] = Map([])
  let directories : Map[String, String] = Map([])
  for route in routes {
    let mut directory = "/"
    for i, segment in route.segments {
      let name = segment.to_lower()
      if name == "index.html" ||
        (i == 0 && name == "style.css") ||
        segment.has_suffix(".") ||
        segment.has_suffix(" ") {
        raise RouteError("\{route.source}: invalid route segment \{segment}")
      }
      directory = "\{directory}\{encode_url_component(segment)}/"
      let key = directory.to_lower()
      if directories.get(key) is Some(other) && other != directory {
        raise RouteError(
          "\{route.source}: \{directory} conflicts with \{other} on case-insensitive filesystems",
        )
      }
      directories[key] = directory
    }
    let url = route.url()
    if pages.get(url) is Some(other) {
      raise RouteError(
        "\{url}: both \{other} and \{route.source} define this route",
      )
    }
    pages[url] = route.source
  }
}

///|
async fn scan_routes(
  dir : String,
  parents : Array[String],
  inherited : Array[String],
  routes : Array[Route],
) -> Unit {
  let layouts = if file_kind(@platform.join(dir, "_layout.typ"))
    is Some(Regular) {
    [..inherited, [..parents, "_layout.typ"].join("/")]
  } else {
    inherited
  }
  let names = @fs.readdir(dir, sort=true)
  for name in names {
    if name.has_prefix("_") || name.has_prefix(".") {
      continue
    }
    let path = @platform.join(dir, name)
    match file_kind(path) {
      Some(Directory) => scan_routes(path, [..parents, name], layouts, routes)
      Some(Regular) if name.strip_suffix(".typ") is Some(stem) => {
        let segments = if stem == "index" {
          parents
        } else {
          [..parents, stem.to_owned()]
        }
        routes.push({ source: [..parents, name].join("/"), segments, layouts, })
      }
      _ => ()
    }
  }
}

///|
fn encode_url_component(text : String) -> String {
  let url = StringBuilder()
  let hex = "0123456789ABCDEF"
  for byte in @utf8.encode(text) {
    let value = byte.to_int()
    let char = value.unsafe_to_char()
    if char is ('a'..<='z' | 'A'..<='Z' | '0'..<='9' | '-' | '_' | '.' | '~') {
      url.write_char(char)
    } else {
      url.write_char('%')
      url.write_char(hex[value / 16].to_int().unsafe_to_char())
      url.write_char(hex[value % 16].to_int().unsafe_to_char())
    }
  }
  url.to_string()
}

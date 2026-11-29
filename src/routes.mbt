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
    segments => "/\{segments.join("/")}/"
  }
}

///|
fn Route::output_dir(self : Route, root : String) -> String {
  self.segments.fold(init=root, @platform.join)
}

///|
async fn discover_routes(root : String) -> Array[Route] {
  let routes = []
  scan_routes(root, [], [], routes)
  validate_routes(routes)
  routes
}

///|
fn validate_routes(routes : ArrayView[Route]) -> Unit raise BuildError {
  let pages : Map[String, String] = Map([])
  for route in routes {
    for segment in route.segments {
      guard @site_path.is_route_segment(segment[:]) else {
        raise RouteError(
          "\{route.source}: invalid route segment \{segment}; use lowercase ASCII letters, digits, or hyphens",
        )
      }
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
  let layouts = if @site_path.file_kind(@platform.join(dir, "_layout.typ"))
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
    match @site_path.file_kind(path) {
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

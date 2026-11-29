///|
priv struct Route {
  source : String
  segments : Array[@site_path.RouteSegment]
  layouts : Array[String]
}

///|
fn Route::from_page(
  source : String,
  parents : ArrayView[String],
  stem : StringView,
  layouts : Array[String],
) -> Route raise BuildError {
  fn parse_segment(
    part : StringView,
  ) -> @site_path.RouteSegment raise BuildError {
    guard @site_path.RouteSegment::parse(part) is Some(segment) else {
      raise RouteError(
        "\{source}: invalid route segment \{part}; use lowercase ASCII letters, digits, or hyphens",
      )
    }
    segment
  }
  let segments = parents.map(part => parse_segment(part[:]))
  if stem != "index" {
    segments.push(parse_segment(stem))
  }
  { source, segments, layouts, }
}

///|
fn Route::url(self : Route) -> String {
  match self.segments {
    [] => "/"
    segments => "/\{segments.map(segment => segment.as_string()).join("/")}/"
  }
}

///|
fn Route::output_dir(self : Route, root : String) -> String {
  self.segments.fold(init=root, (dir, segment) => {
    @platform.join(dir, segment.as_string())
  })
}

///|
async fn discover_routes(root : String) -> Array[Route] {
  let routes : Map[String, Route] = Map([])
  async fn scan(
    dir : String,
    parents : Array[String],
    inherited : Array[String],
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
        Some(Directory) => scan(path, [..parents, name], layouts)
        Some(Regular) if name.strip_suffix(".typ") is Some(stem) => {
          // Ancestor directory names must be valid only for actual pages.
          let route = Route::from_page(
            [..parents, name].join("/"),
            parents,
            stem,
            layouts,
          )
          let url = route.url()
          if routes.get(url) is Some(other) {
            raise RouteError(
              "\{url}: both \{other.source} and \{route.source} define this route",
            )
          }
          routes[url] = route
        }
        _ => ()
      }
    }
  }
  scan(root, [], [])
  routes.values().to_array()
}

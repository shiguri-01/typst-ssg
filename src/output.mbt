///|
async fn resolve_output_path(path : @path.Path) -> @path.Path {
  @path.Path(@fs.realpath(path.to_string())) catch {
    @os_error.OsError(NotFound, ..) => {
      let parent = path.dirname()
      guard parent != path else {
        raise RouteError("\{path}: cannot resolve output directory")
      }
      resolve_output_path(parent).join(@path.Path(path.basename().to_owned()))
    }
    error => raise error
  }
}

///|
fn contains_path(root : @path.Path, child : @path.Path) -> Bool raise {
  let relative = child.relative(base=root)
  let name = relative.to_string()
  !relative.is_absolute() && name != ".." && !name.has_prefix("..\{@path.sep}")
}

///|
async fn validate_output(source : String, output : String) -> @path.Path {
  guard !output.is_empty() else {
    raise RouteError("expected an output directory")
  }
  let windows = @path.sep == '\\'
  let separators = if windows { "/\\" } else { "/" }
  let trimmed = output.trim_end(chars=separators)
  let path = if trimmed.is_empty() || (windows && trimmed.has_suffix(":")) {
    output
  } else {
    trimmed.to_owned()
  }
  match @site_path.file_kind(path) {
    Some(Directory) | None => ()
    Some(_) => raise RouteError("\{output}: expected an output directory")
  }
  let destination = resolve_output_path(@path.Path(path))
  let source = @path.Path(source)
  if destination.dirname() == destination ||
    contains_path(destination, source) ||
    contains_path(source, destination) {
    raise RouteError(
      "\{output}: output directory must be separate from the source",
    )
  }
  destination
}

///|
async fn create_output_workspace(parent : String) -> String {
  for ;; {
    let suffix = @random.uint64().to_string(radix=16)
    let path = @platform.join(parent, ".typst-ssg-\{suffix}")
    try @fs.mkdir(path, permission=0o700) catch {
      @os_error.OsError(AlreadyExists, ..) => ()
      error => raise error
    } noraise {
      _ => return path
    }
  }
}

///|
async fn publish_output(
  staged : String,
  output : String,
  previous : String,
) -> Unit {
  @async.protect_from_cancel(() => {
    match @site_path.file_kind(output) {
      None => @fs.rename(staged, output, replace=false)
      Some(Directory) => {
        @fs.rename(output, previous, replace=false)
        let published = Ok(@fs.rename(staged, output, replace=false)) catch {
          error => Err(error)
        }
        if published is Err(error) {
          @fs.rename(previous, output, replace=false) catch {
            restore_error =>
              raise RouteError(
                "\{output}: could not publish (\{error}) or restore (\{restore_error}); previous output is at \{previous}",
              )
          }
          raise error
        }
        @fs.remove(previous, recursive=true)
      }
      Some(_) => raise RouteError("\{output}: expected an output directory")
    }
  })
}

///|
async fn write_output(
  output : @path.Path,
  pages : ArrayView[(Route, String)],
  stylesheet : Bytes,
) -> Unit {
  let parent = output.dirname().to_string()
  @fs.mkdir(parent, recursive=true, allow_existing=true)
  let workspace = @async.protect_from_cancel(() => {
    create_output_workspace(parent)
  })
  let staged = @platform.join(workspace, "site")
  let previous = @platform.join(workspace, "previous")
  defer {
    @fs.remove(staged, recursive=true, allow_missing=true)
    // Keep the previous output if restoration failed.
    @fs.remove(workspace) catch {
      @os_error.OsError(NotEmpty, ..) => ()
      error => raise error
    }
  }
  @fs.mkdir(staged)
  for page in pages {
    let (route, html) = page
    let dir = route.output_dir(staged)
    @fs.mkdir(dir, recursive=true, allow_existing=true)
    @fs.write_text(@platform.join(dir, "index.html"), html)
  }
  @fs.write_binary(@platform.join(staged, "style.css"), stylesheet)
  publish_output(staged, output.to_string(), previous)
}

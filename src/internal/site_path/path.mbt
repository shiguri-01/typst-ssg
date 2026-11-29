///|
pub async fn file_kind(path : String) -> @fs.FileKind? {
  Some(@fs.kind(path, follow_symlink=false)) catch {
    @os_error.OsError(NotFound, ..) => None
    error => raise error
  }
}

///|
/// A nonempty route segment made up of lowercase ASCII letters, digits, or hyphens.
pub struct RouteSegment {
  priv value : String
}

///|
pub fn RouteSegment::parse(segment : StringView) -> RouteSegment? {
  guard !segment.is_empty() else { return None }
  for char in segment {
    guard char is ('a'..<='z' | '0'..<='9' | '-') else { return None }
  }
  Some({ value: segment.to_owned(), })
}

///|
pub fn RouteSegment::as_string(self : RouteSegment) -> String {
  self.value
}

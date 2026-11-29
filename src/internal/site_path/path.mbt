///|
pub async fn file_kind(path : String) -> @fs.FileKind? {
  Some(@fs.kind(path, follow_symlink=false)) catch {
    @os_error.OsError(NotFound, ..) => None
    error => raise error
  }
}

///|
pub fn is_route_segment(segment : StringView) -> Bool {
  guard !segment.is_empty() else { return false }
  for char in segment {
    guard char is ('a'..<='z' | '0'..<='9' | '-') else { return false }
  }
  true
}

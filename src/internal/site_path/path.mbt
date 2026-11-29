///|
pub async fn file_kind(path : String) -> @fs.FileKind? {
  Some(@fs.kind(path, follow_symlink=false)) catch {
    @os_error.OsError(NotFound, ..) => None
    error => raise error
  }
}

///|
pub fn encode_url_component(text : String) -> String {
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

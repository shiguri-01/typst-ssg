///|
let page_content_class = "ssg-content"

///|
fn typst_path(path : String) -> String {
  let escaped = path
    .replace_all(old="\\", new="\\\\")
    .replace_all(old="\"", new="\\\"")
    .replace_all(old="\n", new="\\n")
    .replace_all(old="\r", new="\\r")
    .replace_all(old="\t", new="\\t")
  "\"/\{escaped}\""
}

///|
fn Route::entry_source(self : Route) -> @syntax.Source raise {
  let source = StringBuilder()
  for i, layout in self.layouts {
    source.write_string(
      "#import \{typst_path(layout)}: layout as layout-\{i}\n",
    )
  }
  source.write_string("#import \{typst_path(self.source)} as page\n")
  // Typst only permits document metadata at the outermost level.
  let preamble =
    #|#let info = if "page-info" in page { page.page-info } else { (:) }
    #|#let lang = info.remove("lang", default: "en")
    #|#set text(lang: lang)
    #|#set document(..info)
    #|#
  source.write_string(preamble)
  for i in 0..<self.layouts.length() {
    source.write_string("layout-\{i}(")
  }
  source.write_string(
    "html.elem(\"div\", attrs: (class: \"\{page_content_class}\"), include page)",
  )
  for _ in self.layouts {
    source.write_char(')')
  }
  // Give the wrapper its own identity without shadowing the actual page.
  let path = @syntax.VirtualPath::new(self.source)
  let id = @syntax.FileId::unique(@syntax.RootedPath::new(Project, path))
  @syntax.Source::new(id, source.to_string())
}

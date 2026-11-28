///|
priv suberror CompileError {
  CompileError(String)
}

///|
priv struct Article {
  stem : String
  info : @library.DocumentInfo
  html : String
}

///|
fn compile_article(
  world : SiteWorld,
  name : String,
  stem : String,
) -> Article raise {
  try {
    let result : @library.Warned[
      Result[@html.HtmlDocument, Array[@library.SourceDiagnostic]],
    ] = @typst.compile(world)
    let document = match result.output {
      Ok(document) => document
      Err(errors) => raise @library.SourceError(errors)
    }
    for node in document.root().children {
      if node is Element(head) && head.tag == @library.tag_head {
        head.children.push(
          Element(
            @html.HtmlElement::new(@library.tag_link)
            .with_attr(@library.attr_rel, "stylesheet")
            .with_attr(@library.attr_href, "../style.css"),
          ),
        )
      }
    }
    add_table_of_contents(document.root())
    let html = @html.html(document, @html.HtmlOptions::default())
    { stem, info: document.info(), html, }
  } catch {
    @library.SourceError(errors) => {
      let messages = errors.map(error => error.message).join("\n")
      raise CompileError("\{name}: \{messages}")
    }
  }
}

///|
fn article_url(filename : String) -> String {
  "articles/\{encode_url_component(filename)}"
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

///|
fn escape_html_text(text : String) -> String {
  text
  .replace_all(old="&", new="&amp;")
  .replace_all(old="<", new="&lt;")
  .replace_all(old=">", new="&gt;")
}

///|
fn index_html(articles : Array[Article]) -> String {
  let index = StringBuilder()
  let header =
    #|<!DOCTYPE html>
    #|<html lang="en">
    #|<head>
    #|<meta charset="utf-8">
    #|<meta name="viewport" content="width=device-width, initial-scale=1">
    #|<title>typst-ssg</title>
    #|<link rel="stylesheet" href="style.css">
    #|</head>
    #|<body>
    #|<h1>typst-ssg</h1>
    #|<ul>
    #|
  index.write_string(header)
  for article in articles {
    let title = match article.info.title {
      Some(title) if !title.trim().is_empty() => title
      _ => article.stem
    }
    let label = escape_html_text(title)
    let href = article_url("\{article.stem}.html")
    index.write_string("<li><a href=\"\{href}\">\{label}</a>")
    if article.info.description is Some(description) &&
      !description.trim().is_empty() {
      index.write_string("<br>\{escape_html_text(description)}")
    }
    if !article.info.keywords.is_empty() {
      let keywords = escape_html_text(article.info.keywords.join(", "))
      index.write_string("<br>\{keywords}")
    }
    index.write_string("</li>\n")
  }
  index.write_string("</ul>\n</body>\n</html>\n")
  index.to_string()
}

///|
async fn generate() -> Unit {
  let names = @platform.read_dir("contents")
  names.sort()
  let root = @kit.FsRoot::new(@platform.canonicalize("contents"))
  let fonts = @kit.FontStore::new()
  fonts.extend_all(@kit.embedded())
  let library = @typst.library_builder([@library.html_format()])
    .with_features(@library.Features([Html]))
    .build()
  let time = @kit.Time::system()
  let files = @kit.FileStore::new(SiteFiles::{
    root,
    packages: @kit.SystemPackages::new(),
  })
  let articles = []
  for name in names {
    if name.strip_suffix(".typ") is Some(stem) &&
      @platform.stat_kind(@platform.join("contents", name)) is File {
      let path = @syntax.VirtualPath::new(name)
      let main = @syntax.RootedPath::new(Project, path).intern()
      let article = compile_article(
        { library, main, files, fonts, time, },
        name,
        stem.to_owned(),
      )
      articles.push(article)
    }
  }
  @platform.create_dir_all("dist/articles")
  let generated = Set([])
  for article in articles {
    let filename = "\{article.stem}.html"
    @platform.write_file(
      @platform.join("dist/articles", filename),
      @utf8.encode(article.html),
    )
    generated.add(filename)
  }
  for entry in @platform.read_dir_entries("dist/articles") {
    if entry.kind is Some(File) &&
      entry.name.has_suffix(".html") &&
      !generated.contains(entry.name) {
      @fs.remove(@platform.join("dist/articles", entry.name))
    }
  }
  @platform.write_file("dist/style.css", @platform.read_file("src/style.css"))
  @platform.write_file("dist/index.html", @utf8.encode(index_html(articles)))
}

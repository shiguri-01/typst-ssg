///|
/// Errors reported while validating routes or compiling Typst pages.
pub suberror BuildError {
  CompileError(String)
  RouteError(String)
}

///|
fn compile_page(world : SiteWorld, route : Route) -> String raise {
  let result : @library.Warned[
    Result[@html.HtmlDocument, Array[@library.SourceDiagnostic]],
  ] = @typst.compile(world)
  let document = match result.output {
    Ok(document) => document
    Err(errors) => {
      let messages = errors.map(error => error.message).join("\n")
      raise CompileError("\{route.source}: \{messages}")
    }
  }
  let stylesheet = "\{String::repeat("../", route.segments.length())}style.css"
  for node in document.root().children {
    if node is Element(head) && head.tag == @library.tag_head {
      head.children.push(
        Element(
          @html.HtmlElement::new(@library.tag_link)
          .with_attr(@library.attr_rel, "stylesheet")
          .with_attr(@library.attr_href, stylesheet),
        ),
      )
    }
  }
  add_table_of_contents(document.root())
  @html.html(document, @html.HtmlOptions::default())
}

///|
/// Compiles the Typst pages under `source_root` and writes HTML and CSS to
/// `output_root`. Use a dedicated output directory. Its contents are replaced
/// after all pages compile successfully.
pub async fn build(
  source_root : String,
  output_root : String,
  stylesheet : Bytes,
) -> Unit {
  let routes = discover_routes(source_root)
  let root = @kit.FsRoot::new(@platform.canonicalize(source_root))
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
  let pages = routes.map(route => {
    let entry = route.entry_source()
    compile_page({ library, entry, files, fonts, time, }, route)
  })
  // The output tree is entirely generated. Reset it only after compilation succeeds.
  match @site_path.file_kind(output_root) {
    Some(Directory) => @fs.remove(output_root, recursive=true)
    None => ()
    Some(_) => raise RouteError("\{output_root}: expected an output directory")
  }
  @fs.mkdir(output_root, recursive=true)
  for i, route in routes {
    let dir = route.output_dir(output_root)
    @fs.mkdir(dir, recursive=true, allow_existing=true)
    @fs.write_text(@platform.join(dir, "index.html"), pages[i])
  }
  @fs.write_binary(@platform.join(output_root, "style.css"), stylesheet)
}

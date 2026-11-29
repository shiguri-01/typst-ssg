///|
/// Errors reported while validating a build or compiling Typst pages.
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
/// `output_root`. Use a dedicated output directory outside `source_root`.
/// Its contents are replaced after all pages and assets are written to staging.
pub async fn build(
  source_root : String,
  output_root : String,
  stylesheet : Bytes,
) -> Unit {
  let source = @fs.realpath(source_root)
  let output = validate_output(source, output_root)
  let routes = discover_routes(source_root)
  let root = @kit.FsRoot::new(source)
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
    (route, compile_page({ library, entry, files, fonts, time, }, route))
  })
  write_output(output, pages, stylesheet)
}

///|
fn fixture_file(root : String, name : String, text : String) -> Unit raise {
  @platform.write_file(@platform.join(root, name), @utf8.encode(text))
}

///|
async test "build wraps nested pages and preserves page metadata and relative imports" {
  let root = @fs.tmpdir(prefix="typst-ssg")
  defer @fs.remove(root, recursive=true)
  let source = @platform.join(root, "contents")
  let output = @platform.join(root, "dist")
  @platform.create_dir_all(@platform.join(source, "blog"))
  @platform.create_dir_all(@platform.join(source, "_partials"))
  fixture_file(source, "index.typ", "= Home")
  fixture_file(source, "_partials/helper.typ", "#let invisible = [helper]")
  let site_layout =
    #|#let layout(body) = [
    #|  #html.elem("header")[== Site chrome]
    #|  #html.elem("main", body)
    #|]
  fixture_file(source, "_layout.typ", site_layout)
  let blog_layout =
    #|#import "_shared.typ": marker
    #|#let layout(body) = html.elem("article")[#marker #body]
  fixture_file(source, "blog/_layout.typ", blog_layout)
  fixture_file(source, "blog/_shared.typ", "#let marker = [Blog chrome]")
  fixture_file(source, "blog/index.typ", "= Blog home")
  let page_name = "blog/a b#.typ"
  let page_source =
    #|#import "_shared.typ": marker
    #|#let page-info = (title: "Page title", description: "Page description", lang: "ja")
    #|= Page heading
    #|== First section
    #|#marker
    #|== Second section
  fixture_file(source, page_name, page_source)
  let routes = discover_routes(source)
  assert_eq(routes.map(Route::url), ["/blog/a%20b%23/", "/blog/", "/"])
  build(source, output, b"body {}")
  let stylesheet = @platform.join(output, "style.css")
  let home = @fs.read_text(@platform.join(output, "index.html"))
  let page = @platform.join(output, "blog/a b#/index.html")
  let blog_index = @platform.join(output, "blog/index.html")
  assert_eq(@fs.read_binary(stylesheet), b"body {}")
  assert_true(home.contains("href=\"style.css\""))
  assert_true(!home.contains("<article>"))
  let html = @fs.read_text(page)
  assert_true(html.contains("<title>Page title</title>"), msg=html)
  assert_true(html.contains("Page description"), msg=html)
  assert_true(html.contains("<html lang=\"ja\">"), msg=html)
  assert_true(html.contains("aria-label=\"目次\""), msg=html)
  assert_true(html.contains("href=\"../../style.css\""), msg=html)
  guard (
      html.find("<header>"),
      html.find("<main>"),
      html.find("<article>"),
      html.find("<nav"),
      html.find("Page heading"),
    )
    is (Some(header), Some(main), Some(article), Some(nav), Some(heading)) else {
    fail(html)
  }
  assert_true(
    header < main && main < article && article < nav && nav < heading,
    msg=html,
  )
  assert_true(!html.contains(">Site chrome</a>"), msg=html)
  assert_true(html.contains(">First section</a>"), msg=html)
  assert_true(html.contains(">Second section</a>"), msg=html)
  let blog = @fs.read_text(blog_index)
  assert_true(blog.contains("Blog home"))
  assert_true(file_kind(@platform.join(output, "blog/_shared")) is None)
  assert_true(file_kind(@platform.join(output, "_partials")) is None)
  fixture_file(source, "broken.typ", "#unknown-field")
  let failed = try {
    build(source, output, b"replacement")
    false
  } catch {
    CompileError(_) => true
    error => raise error
  }
  assert_true(failed)
  assert_eq(@fs.read_text(page), html)
  assert_eq(@fs.read_binary(stylesheet), b"body {}")
  @fs.remove(@platform.join(source, "broken.typ"))
  @fs.remove(@platform.join(source, page_name))
  build(source, output, b"")
  assert_true(file_kind(page) is None)
  assert_eq(@fs.read_text(blog_index), blog)
}

///|
test "route URL encoding uses UTF-8" {
  assert_eq(
    encode_url_component("日本 語#"),
    "%E6%97%A5%E6%9C%AC%20%E8%AA%9E%23",
  )
}

///|
test "route directories cannot conflict with generated files or casing" {
  let reserved = try {
    validate_routes([
      { source: "style.css.typ", segments: ["style.css"], layouts: [], },
    ])
    None
  } catch {
    RouteError(message) => Some(message)
  }
  guard reserved is Some(message) else {
    fail("expected a reserved path error")
  }
  assert_true(message.contains("invalid route segment style.css"))
  let mixed_case = try {
    validate_routes([
      { source: "Blog.typ", segments: ["Blog"], layouts: [], },
      { source: "blog/post.typ", segments: ["blog", "post"], layouts: [], },
    ])
    None
  } catch {
    RouteError(message) => Some(message)
  }
  guard mixed_case is Some(message) else {
    fail("expected a directory case conflict")
  }
  assert_true(message.contains("/blog/ conflicts with /Blog/"))
}

///|
async test "file and directory index cannot define the same route" {
  let root = @fs.tmpdir(prefix="typst-ssg")
  defer @fs.remove(root, recursive=true)
  @platform.create_dir_all(@platform.join(root, "blog"))
  fixture_file(root, "blog.typ", "")
  fixture_file(root, "blog/index.typ", "")
  let result = Ok(discover_routes(root)) catch { error => Err(error) }
  guard result is Err(RouteError(message)) else {
    fail("expected a route conflict")
  }
  assert_true(message.contains("/blog/"))
  assert_true(message.contains("blog.typ"))
  assert_true(message.contains("blog/index.typ"))
}

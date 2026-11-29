///|
let heading_tags : ReadOnlyArray[@library.HtmlTag] = [
  @library.tag_h1, @library.tag_h2, @library.tag_h3, @library.tag_h4, @library.tag_h5,
  @library.tag_h6,
]

///|
fn heading_level(tag : @library.HtmlTag) -> Int32 {
  heading_tags.search(tag).unwrap_or(-1) + 1
}

///|
fn collect_ids(root : @html.HtmlElement) -> Set[String] {
  let ids = Set([])
  fn visit(element : @html.HtmlElement) -> Unit {
    if element.attrs.get(@library.attr_id) is Some(id) {
      ids.add(id)
    }
    for node in element.children {
      match node {
        Element(child) => visit(child)
        Frame(frame) => {
          if frame.id is Some(id) {
            ids.add(id)
          }
          for entry in frame.anchors {
            ids.add(entry.1)
          }
        }
        _ => ()
      }
    }
  }
  visit(root)
  ids
}

///|
fn find_page_content(element : @html.HtmlElement) -> @html.HtmlElement? {
  if element.tag == @library.tag_div &&
    element.attrs.get(@library.attr_class) == Some(page_content_class) {
    return Some(element)
  }
  for node in element.children {
    if node is Element(child) && find_page_content(child) is Some(content) {
      return Some(content)
    }
  }
  None
}

///|
fn collect_headings(root : @html.HtmlElement) -> Array[@html.HtmlElement] {
  let headings = []
  fn visit(element : @html.HtmlElement) -> Unit {
    if heading_level(element.tag) > 0 {
      headings.push(element)
    }
    for node in element.children {
      if node is Element(child) {
        visit(child)
      }
    }
  }
  visit(root)
  headings
}

///|
fn section_headings(
  headings : ArrayView[@html.HtmlElement],
) -> ArrayView[@html.HtmlElement] {
  if headings is [first, .. rest] {
    let first_level = heading_level(first.tag)
    // A single outer heading serves as the article title.
    if rest.all(heading => heading_level(heading.tag) > first_level) {
      return rest
    }
  }
  headings
}

///|
fn heading_text(heading : @html.HtmlElement) -> String {
  let text = StringBuilder()
  fn write_text(nodes : Array[@html.HtmlNode]) -> Unit {
    for node in nodes {
      match node {
        Text(value, _) => text.write_string(value)
        Element(child) => write_text(child.children)
        _ => ()
      }
    }
  }
  write_text(heading.children)
  text.to_string()
}

///|
fn encode_fragment(text : String) -> String {
  let fragment = StringBuilder()
  let hex = "0123456789ABCDEF"
  for byte in @utf8.encode(text) {
    let value = byte.to_int()
    let char = value.unsafe_to_char()
    if char is ('a'..<='z' | 'A'..<='Z' | '0'..<='9' | '-' | '_' | '.' | '~') {
      fragment.write_char(char)
    } else {
      fragment.write_char('%')
      fragment.write_char(hex[value / 16].to_int().unsafe_to_char())
      fragment.write_char(hex[value % 16].to_int().unsafe_to_char())
    }
  }
  fragment.to_string()
}

///|
fn add_table_of_contents(root : @html.HtmlElement) -> Unit {
  guard find_page_content(root) is Some(content) else { return }
  let headings = section_headings(collect_headings(content)[:])
  guard headings.length() >= 2 else { return }
  let ids = collect_ids(root)
  let items : Array[@html.HtmlNode] = []
  let mut next_id = 1
  for heading in headings {
    let id = match heading.attrs.get(@library.attr_id) {
      Some(id) if !id.is_empty() => id
      existing => {
        while ids.contains("toc-section-\{next_id}") {
          next_id += 1
        }
        let id = "toc-section-\{next_id}"
        next_id += 1
        heading.attrs = heading.attrs.copy()
        if existing is Some(_) {
          ignore(heading.attrs.set_existing(@library.attr_id, id))
        } else {
          heading.attrs.push(@library.attr_id, id)
        }
        id
      }
    }
    let link = @html.HtmlElement::new(@library.tag_a)
      .with_attr(@library.attr_href, "#\{encode_fragment(id)}")
      .with_children([@html.HtmlNode::text(heading_text(heading), heading.span)])
    items.push(
      Element(
        @html.HtmlElement::new(@library.tag_li).with_children([Element(link)]),
      ),
    )
  }
  let label = match root.attrs.get(@library.attr_lang) {
    Some(lang) if lang == "ja" || lang.has_prefix("ja-") => "目次"
    _ => "Contents"
  }
  let title = @html.HtmlElement::new(@library.tag_p).with_children([
    @html.HtmlNode::text(label, content.span),
  ])
  let list = @html.HtmlElement::new(@library.tag_ul).with_children(items)
  let nav = @html.HtmlElement::new(@library.tag_nav)
    .with_attr(@library.attr_aria_label, label)
    .with_children([Element(title), Element(list)])
  content.children.insert(0, Element(nav))
}

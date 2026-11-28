///|
fn heading_level(tag : @library.HtmlTag) -> Int32 {
  let tags = [
    @library.tag_h1, @library.tag_h2, @library.tag_h3, @library.tag_h4, @library.tag_h5,
    @library.tag_h6,
  ]
  tags.search(tag).unwrap_or(-1) + 1
}

///|
fn collect_headings(
  element : @html.HtmlElement,
  headings : Array[@html.HtmlElement],
  ids : Set[String],
) -> Unit {
  if element.attrs.get(@library.attr_id) is Some(id) {
    ids.add(id)
  }
  if heading_level(element.tag) > 0 {
    headings.push(element)
  }
  for node in element.children {
    match node {
      Element(child) => collect_headings(child, headings, ids)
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

///|
fn write_heading_text(
  nodes : Array[@html.HtmlNode],
  text : StringBuilder,
) -> Unit {
  for node in nodes {
    match node {
      Text(value, _) => text.write_string(value)
      Element(child) => write_heading_text(child.children, text)
      _ => ()
    }
  }
}

///|
fn add_table_of_contents(root : @html.HtmlElement) -> Unit {
  let headings = []
  let ids = Set([])
  collect_headings(root, headings, ids)
  guard headings.length() >= 2 else { return }
  let first_level = heading_level(headings[0].tag)
  // A single outer heading serves as the article title.
  let start = if headings[1:].all(heading => {
      heading_level(heading.tag) > first_level
    }) {
    1
  } else {
    0
  }
  guard headings.length() - start >= 2 else { return }
  for node in root.children {
    if node is Element(body) && body.tag == @library.tag_body {
      let items : Array[@html.HtmlNode] = []
      let mut next_id = 1
      for heading in headings[start:] {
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
        let text = StringBuilder()
        write_heading_text(heading.children, text)
        let label = text.to_string()
        let link = @html.HtmlElement::new(@library.tag_a)
          .with_attr(@library.attr_href, "#\{encode_url_component(id)}")
          .with_children([@html.HtmlNode::text(label, heading.span)])
        items.push(
          Element(
            @html.HtmlElement::new(@library.tag_li).with_children([
              Element(link),
            ]),
          ),
        )
      }
      let label = match root.attrs.get(@library.attr_lang) {
        Some(lang) if lang == "ja" || lang.has_prefix("ja-") => "目次"
        _ => "Contents"
      }
      let title = @html.HtmlElement::new(@library.tag_p).with_children([
        @html.HtmlNode::text(label, body.span),
      ])
      let list = @html.HtmlElement::new(@library.tag_ul).with_children(items)
      let nav = @html.HtmlElement::new(@library.tag_nav)
        .with_attr(@library.attr_aria_label, label)
        .with_children([Element(title), Element(list)])
      body.children.insert(0, Element(nav))
    }
  }
}

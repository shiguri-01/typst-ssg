///|
test "index links encode filenames and escape labels" {
  let page = index_html([
    { stem: "a & <日本語>#", info: @library.DocumentInfo::new(), html: "", },
  ])
  assert_true(
    page.contains(
      "<a href=\"articles/a%20%26%20%3C%E6%97%A5%E6%9C%AC%E8%AA%9E%3E%23.html\">a &amp; &lt;日本語&gt;#</a>",
    ),
  )
}

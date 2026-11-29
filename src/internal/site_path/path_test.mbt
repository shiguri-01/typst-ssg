///|
test "route segment parsing preserves valid text and rejects invalid segments" {
  let input = "before/post-2/after"
  guard @site_path.RouteSegment::parse(input[7:13]) is Some(segment) else {
    fail("expected a valid route segment")
  }
  assert_eq(segment.as_string(), "post-2")
  for invalid in ["", "Blog", "post_2", "a/b", "..", "日本語"] {
    assert_true(@site_path.RouteSegment::parse(invalid[:]) is None, msg=invalid)
  }
}

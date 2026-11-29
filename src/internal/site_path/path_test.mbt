///|
test "route URL encoding uses UTF-8" {
  assert_eq(
    @site_path.encode_url_component("日本 語#"),
    "%E6%97%A5%E6%9C%AC%20%E8%AA%9E%23",
  )
}

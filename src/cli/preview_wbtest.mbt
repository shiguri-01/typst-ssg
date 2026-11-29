///|
async test "preview serves nested routes over HTTP" {
  let root = @fs.tmpdir(prefix="typst-ssg-preview")
  defer @fs.remove(root, recursive=true)
  let page_dir = @platform.join(root, "blog/post-2")
  @fs.mkdir(page_dir, recursive=true)
  @fs.write_binary(@platform.join(page_dir, "index.html"), b"hello")
  let server = @http.Server(@socket.Addr::parse("127.0.0.1:0"))
  defer server.close()
  let base = "http://\{server.addr}"
  @async.with_task_group(group => {
    group.spawn_bg(no_wait=true, () => serve_preview(server, root))
    let url = "\{base}/blog/post-2/?preview=1"
    let (get, body) = @http.get(url)
    assert_eq(get.code, 200)
    assert_eq(body.binary(), b"hello")
    let (head, body) = @http.request_binary(Head, url, b"")
    assert_eq(head.code, 200)
    assert_eq(head.headers.get("Content-Length"), Some("5"))
    assert_eq(body.binary(), b"")
    for path in ["/blog/missing/", "/Blog/post-2/"] {
      let (missing, _) = @http.get("\{base}\{path}")
      assert_eq(missing.code, 404, msg=path)
    }
    let (post, _) = @http.request_binary(Post, url, b"")
    assert_eq(post.code, 405)
    assert_eq(post.headers.get("Allow"), Some("GET, HEAD"))
  })
}

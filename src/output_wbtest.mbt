///|
async test "build accepts a separate output directory and rejects overlapping paths" {
  let root = @fs.tmpdir(prefix="typst-ssg-overlap")
  defer @fs.remove(root, recursive=true)
  let source = @platform.join(root, "contents")
  @fs.mkdir(source)
  let index = @platform.join(source, "index.typ")
  @fs.write_text(index, "= Original")
  let source_alias = @platform.join(source, "../contents/")
  let missing_child = @platform.join(source, "generated/dist")
  for output in [source, root, source_alias, missing_child] {
    let result = Ok(build(source, output, b"")) catch { error => Err(error) }
    assert_true(result is Err(RouteError(_)), msg=output)
    assert_eq(@fs.read_text(index), "= Original")
  }
  assert_true(@site_path.file_kind(@platform.join(source, "generated")) is None)
  let output = @platform.join(root, "contents-output/nested/dist")
  build(source, output, b"body {}")
  assert_eq(@fs.read_binary(@platform.join(output, "style.css")), b"body {}")
}

///|
async test "publish_output reports a missing staged directory and preserves existing output" {
  let root = @fs.tmpdir(prefix="typst-ssg-publish")
  defer @fs.remove(root, recursive=true)
  let output = @platform.join(root, "dist")
  let missing_staged_site = @platform.join(root, "staged")
  let previous = @platform.join(root, "previous")
  @fs.mkdir(output)
  let index = @platform.join(output, "index.html")
  @fs.write_text(index, "original")
  let result = Ok(publish_output(missing_staged_site, output, previous)) catch {
    error => Err(error)
  }
  assert_true(result is Err(@os_error.OsError(NotFound, ..)))
  assert_eq(@fs.read_text(index), "original")
  assert_true(@site_path.file_kind(previous) is None)
}

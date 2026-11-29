name = "shiguri-01/typst-ssg"

version = "0.1.0"

readme = "README.mbt.md"

license = "Apache-2.0"

source = "src"

preferred_target = "native"

import {
  "moonbitlang/typst@0.1.10",
  // Typst's transitive async dependency must share the core/async runtime.
  "moonbitlang/async@0.22.10",
}

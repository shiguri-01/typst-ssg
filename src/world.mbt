///|
priv struct SiteWorld {
  library : @library.Library
  main : @syntax.FileId
  files : @kit.FileStore[SiteFiles]
  fonts : @kit.FontStore
  time : @kit.Time
}

///|
priv struct SiteFiles {
  root : @kit.FsRoot
  packages : @kit.SystemPackages
}

///|
impl @kit.FileLoader for SiteFiles with fn load(self, id) {
  let root = match id.root() {
    Project => self.root
    Package(spec) =>
      self.packages.obtain(spec) catch {
        err => raise @library.FileError::Package(err)
      }
  }
  root.load(id.vpath())
}

///|
impl @library.World for SiteWorld with fn library(self) {
  self.library
}

///|
impl @library.World for SiteWorld with fn main(self) {
  self.main
}

///|
impl @library.World for SiteWorld with fn source(self, id) {
  self.files.source(id)
}

///|
impl @library.World for SiteWorld with fn file(self, id) {
  self.files.file(id)
}

///|
impl @library.World for SiteWorld with fn book(self) {
  self.fonts.book()
}

///|
impl @library.World for SiteWorld with fn font(self, index) {
  self.fonts.font(index)
}

///|
impl @library.World for SiteWorld with fn today(self, offset) {
  self.time.today(offset)
}

# typst-ssg

リポジトリのルートで `moon run src/cli -- build` を実行すると、`contents/` 以下の Typst ページから静的サイトを生成します。`dist/` は生成物専用です。ビルド時に作り直すので、手書きのファイルは置かないでください。

CLI は `src/cli/` にあります。MoonBit から生成処理を呼び出す場合は、`shiguri-01/typst-ssg` パッケージの `build` に原稿ディレクトリ、出力ディレクトリ、CSS のバイト列を渡します。出力ディレクトリは原稿ディレクトリと重ならない場所を指定してください。すべての HTML と CSS の書き込みが済んでから、既存の出力を差し替えます。

| 原稿 | URL | 生成先 |
| --- | --- | --- |
| `contents/index.typ` | `/` | `dist/index.html` |
| `contents/about.typ` | `/about/` | `dist/about/index.html` |
| `contents/blog/index.typ` | `/blog/` | `dist/blog/index.html` |
| `contents/blog/post-2.typ` | `/blog/post-2/` | `dist/blog/post-2/index.html` |

公開ページのファイル名（`.typ` を除く）と、`contents/` からのディレクトリ名には、英小文字 `a-z`、数字 `0-9`、ハイフン `-` を使います。ビルド時に名前を検証し、規則に合わない原稿のパスをエラーに表示します。URL では各要素を `/` で区切り、最後にも `/` を付けます。

`_` または `.` で始まるファイルやディレクトリは公開ページになりません。部品は `_shared.typ` などに置いて、ページやレイアウトから `import` できます。`blog.typ` と `blog/index.typ` のように同じ URL を定義すると、ビルドはエラーになります。

## レイアウト

`_layout.typ` で `layout(body)` を定義すると、そのディレクトリ以下の全ページに適用されます。複数ある場合はルートのレイアウトが最も外側、ページに一番近いレイアウトが最も内側です。各レイアウトでは `body` を一度挿入し、`html` や `head`、`body` タグ自体は生成しません。

```typst
// contents/blog/_layout.typ
#let layout(body) = html.elem("article", attrs: (class: "post"))[#body]
```

ページの文書情報は、省略可能な `page-info` 辞書で指定します。`lang`（省略時は `en`）以外の項目は Typst の `document` に渡されます。`#set document(...)` はレイアウト内では使えないので、ページやレイアウトには書きません。

```typst
// contents/blog/hello.typ
#let page-info = (title: "はじめまして", lang: "ja")

= はじめまして

ここがページの本文です。
```

本文に節が複数ある場合は本文の先頭に目次が入ります。スタイルは `src/style.css` に記述します。

## プレビュー

`moon run src/cli -- preview` を実行したら、ブラウザで `http://127.0.0.1:8000/` を開きます。プレビューでは表のとおり、末尾が `/` の URL を使います。原稿を変更したらビルドを再実行してください。

Windows では現在の Typst ファイルローダーで日本語などを含むファイルパスを読み込めない場合があります。原稿のパスには ASCII 文字を使ってください。本文やタイトルには日本語も使えます。

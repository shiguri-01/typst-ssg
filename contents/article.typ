#let page-info = (
  title: "記事の生成",
  description: "Typst 原稿から静的サイトを生成する手順を説明します。",
  lang: "ja",
)

= 記事の生成

このリポジトリでは、`contents/` にある Typst ファイルから記事の HTML を生成します。

== 原稿を作成する

`contents/` に拡張子が `.typ` のファイルを作成します。たとえば `contents/about.typ` は `/about/` として公開されます。

- 記事のタイトルを `page-info` と最初の見出しに設定します。
- 本文を節に分けます。
  - 節の見出しには `==` を使います。
  - 段落は空行で区切ります。

== HTML を生成する

リポジトリのルートで次のコマンドを実行します。

```sh
moon run src -- build
```

このページは `dist/article/index.html` に、トップページは `dist/index.html` に出力されます。

== サイトを公開する

生成したサイトは `dist/` を静的ホスティングに配置して公開できます。

原稿の変更を反映する手順は README に記載されています。

#quote(block: true)[記事を変更した場合は生成コマンドを再実行します。]

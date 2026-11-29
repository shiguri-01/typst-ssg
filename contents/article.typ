#let page-info = (
  title: "記事の生成と確認",
  description: "Typst 原稿の作成、HTML の生成、プレビューの手順を説明します。",
  lang: "ja",
)

= 記事の生成と確認

このリポジトリでは、`contents/` にある Typst ファイルから記事の HTML を生成します。この記事では、ファイルの作成からプレビューでの確認までの手順を説明します。

== 原稿を作成する

`contents/` に拡張子が `.typ` のファイルを作成します。たとえば `contents/about.typ` は `/about/` として公開されます。

- 記事のタイトルを `page-info` と最初の見出しに設定します。
- 本文を節に分けます。
  - 節の見出しには `==` を使います。
  - 段落は空行で区切ります。

== HTML を生成する

リポジトリのルートで次のコマンドを実行します。

```sh
moon run src/cli -- build
```

このページは `dist/article/index.html` に、トップページは `dist/index.html` に出力されます。

== プレビューで確認する

`moon run src/cli -- preview` でプレビューサーバーを起動します。トップページから対象のページを開き、見出しやリストの階層を確認します。

原稿の変更を反映する手順は README に記載されています。

#quote(block: true)[記事を変更した場合は生成コマンドを再実行します。]

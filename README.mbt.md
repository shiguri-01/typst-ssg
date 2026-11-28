# typst-ssg

リポジトリのルートで `moon run src` を実行すると、`contents/*.typ` から
`dist/articles/` に記事を生成します。`dist/index.html` は記事一覧です。
一覧には拡張子を除いたファイル名を表示します。

`moon run src -- preview` を実行すると、`http://127.0.0.1:8000/` で
`dist/` の生成物を確認できます。記事を変更した場合は生成コマンドを再実行します。

#set document(title: "表")

#set text(lang: "ja")

= 表

各ページで使っている Typst の機能を表にまとめます。

#table(
  columns: 2,
  table.header([ページ], [主な機能]),
  [markup], [強調、箇条書き、コード],
  [math], [インライン数式、別行立ての数式],
  [links], [外部リンク、脚注],
)

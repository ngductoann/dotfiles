; Bản rút gọn của nvim-treesitter queries/ecma/injections.scm (thay thế hẳn, không ;extends).
; Lý do: grammar typescript/tsx rất lớn => MỖI pattern tốn ~5-10ms compile lần đầu mở file.
; Bản gốc ~20 pattern (~70ms) nhưng phần lớn trỏ tới parser KHÔNG cài
; (comment, styled, graphql, groq, glimmer, angular) => chỉ tốn thời gian, không tô gì.
; Giữ highlight cho JSDoc, regex và template HTML/SQL.
; Cài thêm parser nào ở trên => copy lại pattern tương ứng từ bản gốc:
;   ~/.local/share/nvim/site/queries/ecma/injections.scm

(((comment) @_jsdoc_comment
  (#lua-match? @_jsdoc_comment "^/[*][*][^*].*[*]/$")) @injection.content
  (#set! injection.language "jsdoc"))

((regex_pattern) @injection.content
  (#set! injection.language "regex"))

; html`...`, sql`...`, html(`...`)... (tên hàm = tên parser)
(call_expression
  function: (identifier) @injection.language
  arguments: [
    (arguments
      (template_string) @injection.content)
    (template_string) @injection.content
  ]
  (#lua-match? @injection.language "^[a-zA-Z][a-zA-Z0-9]*$")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children)
  (#not-any-of? @injection.language "svg" "css"))

; foo.sql`...` (Vercel Postgres, postgres.js...)
(call_expression
  function: (member_expression
    property: (property_identifier) @injection.language)
  arguments: [
    (arguments
      (template_string) @injection.content)
    (template_string) @injection.content
  ]
  (#eq? @injection.language "sql")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children))

; el.innerHTML = `<html>`
(assignment_expression
  left: (member_expression
    property: (property_identifier) @_prop
    (#any-of? @_prop "outerHTML" "innerHTML"))
  right: (template_string) @injection.content
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children)
  (#set! injection.language "html"))

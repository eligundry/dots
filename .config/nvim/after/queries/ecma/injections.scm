; extends

; /* GraphQL */ `query { ... }`
((comment) @_hint
  .
  (template_string) @injection.content
  (#lua-match? @_hint "^/%*+%s*[Gg][Rr][Aa][Pp][Hh][Qq][Ll]%s*%*/$")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children)
  (#set! injection.language "graphql"))

; /* SQL */ `SELECT ...`
((comment) @_hint
  .
  (template_string) @injection.content
  (#lua-match? @_hint "^/%*+%s*[Ss][Qq][Ll]%s*%*/$")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children)
  (#set! injection.language "sql"))

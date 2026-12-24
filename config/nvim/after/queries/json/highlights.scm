;; extends

; Spellcheck only on the values
(pair
  value: (string
    (string_content) @spell))

(array
  (string
    (string_content) @spell))

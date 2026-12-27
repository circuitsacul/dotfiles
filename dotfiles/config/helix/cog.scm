(define package-name 'helix-config)
(define version "0.1.0")
(define dependencies
{%@@ if helix_steel_teamtype @@%}
  '((#:name teamtype-helix
     #:path {{@@ helix_steel_teamtype | scmquote @@}})))
{%@@ else @@%}
  '())
{%@@ endif @@%}

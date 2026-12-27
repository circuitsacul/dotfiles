{%@@ if helix_steel_teamtype @@%}
(require "teamtype-helix/teamtype.scm")

(teamtype-auto-enable)
{%@@ else @@%}
;; No Steel extensions enabled.
{%@@ endif @@%}

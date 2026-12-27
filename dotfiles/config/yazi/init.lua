-- Journal sorting is enabled only when notebook.moxide is configured.
{%@@ if notebook is defined and (notebook.moxide | default('')) @@%}
local moxide = {{@@ notebook.moxide | luaquote @@}}
local journal = moxide:gsub("/+$", "") .. "/journal"

ps.sub("ind-sort", function(opt)
  opt.dir_first = not cx.active.current.cwd:starts_with(journal)
  return opt
end)
{%@@ endif @@%}

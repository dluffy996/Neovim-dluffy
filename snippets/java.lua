local ls = require("luasnip")
local s = ls.snippet
local t = ls.text_node
local i = ls.insert_node

return {
  s({ trig = "souf", dscr = "System.out.printf()" }, {
    t("System.out.printf("),
    i(1),
    t(");"),
    i(0),
  }),
}

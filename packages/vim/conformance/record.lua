local texts = {
  "|one two three",
  "one tw|o, three.four five",
  "  alpha beta\n|gamma (delta [epsilon] zeta)\n\n  eta \"theta iota\" kappa",
  "first line.\nsecond |line here. And more! yes?\n  third line\n\nfourth paragraph\nlast",
  "fn x() {\n    a|b(c, d);\n}\n",
  "a|b\n\ncd\nefgh\n\n\nij",
  "x = é|汉 + 'q' and `b` <p><i>t</i></p>",
}

local samples = {
  registers = {
    "|dw\nalpha beta gamma\ndelta epsilon",
    "|A; \nfoo\nbar",
    "|x~wx\nabc def\nghi",
    "|iZ \nfoo bar\nbaz",
  },
  increment = {
    "|width: 10px, -3 and 007",
    "x = 0x0f + |0b101 - 9",
    "-1|\nv1.2.3\nno digits here",
    "a|b 99 cd-100",
  },
  sentences = {
    "|One. Two! Three? (Four.) \"Five.\" six",
    "First line\nstill first. Sec|ond here.\n\n\nNew paragraph. Its second.\n  Indented one. e.g.this\nlast",
    "  lead|ing words.  Two spaces.\ttab after.\n\nalone\n",
  },
  lines = {
    "  al|pha beta   \n\tgamma\n\n    delta  \nlast ",
    "one two three   |\n   \nx",
  },
  formatting = {
    "- |one two three four five six seven eight nine ten eleven twelve\n- next item that is also rather long and wraps\nlazy continuation",
    "> quo|ted words that run on and on past the width\n> and more quoted words here\n\nplain text after the quote that is long enough to wrap",
    "1. fir|st numbered item with quite a lot of words in it\n2. second\n\n  indented paragraph with several words to be wrapped here",
    "> - qu|oted list item with enough words to need wrapping twice\n> - short",
  },
  columns = {
    "ab|cdefgh\n汉字汉字汉字\n\tx = 1\nab\tcd\n\nabcdefgh",
    "汉|字ab\nabcdefgh\néàçdefg\n\t\tz",
    "\t|alpha\nbeta gamma delta\n汉 x 字 y",
  },
}

local families = {
  motions = {
    "h", "3l", "j", "2j", "k", "w", "3w", "b", "2b", "e", "2e", "ge", "W", "B", "E", "gE", "0", "^", "$", "2$", "gg", "G", "3G",
    "{", "}", "2}", "fe", "Fe", "te", "Te", "fe;", "fe;,", "te;", "%", "jj", "kk", "$j", "$jk", "+", "-", "3|", "*", "#", "g*",
    "/e<CR>", "?e<CR>", "/e<CR>n", "/e<CR>N",
  },
  delete = {
    "dw", "d2w", "de", "db", "dge", "dW", "dB", "dE", "d0", "d^", "d$", "D", "dd", "2dd", "dj", "dk", "dG", "dgg", "d{", "d}",
    "dfe", "dte", "dFe", "d%", "x", "3x", "X", "dl", "dh", "d/e<CR>", "d*", "dn",
  },
  change = {
    "cwZ<Esc>", "c2wZ<Esc>", "ceZ<Esc>", "cbZ<Esc>", "ccZ<Esc>", "CZ<Esc>", "sZ<Esc>", "SZ<Esc>", "c$Z<Esc>", "cjZ<Esc>",
  },
  objects = {
    "diw", "daw", "diW", "daW", "d2aw", "dis", "das", "dip", "dap", "di(", "da(", "dib", "di[", "da]", "di{", "daB", "di\"", "da\"",
    "di'", "da`", "di<lt>", "dit", "dat", "ciwZ<Esc>", "ci(Z<Esc>", "ci{Z<Esc>", "yip", "viwd", "vapd",
  },
  copying = {
    "yyp", "yyP", "2yyp", "ywP", "ywp", "y$p", "Yp", "yjp", "ykP", "ddp", "ddP", "dwP", "xp", "deep", "yyGp", "\"ayyj\"ap",
    "ddjp", "yiwwviwp", "3p", "yy3p",
  },
  editing = {
    "~", "3~", "rz", "3rz", "J", "gJ", ">>", "<lt><lt>", ">j", ">}", "guw", "gUw", "g~w", "guu", "gUU", "g~~", "gUiw",
    "iZ<Esc>", "aZ<Esc>", "IZ<Esc>", "AZ<Esc>", "oZ<Esc>", "OZ<Esc>", "3iZ<Esc>", "2oZ<Esc>", "RZZ<Esc>", "i<CR><Esc>",
    "o<Esc>", "a<BS><BS><Esc>", "A<C-w><Esc>", "A<C-u><Esc>",
  },
  visual = {
    "vwd", "vllx", "vjd", "Vd", "Vjd", "Vjy<Esc>P", "vey$p", "v$d", "vbd", "vohd", "vwU", "vwu", "vw~", "vwrz", "vjJ",
    "Vj>", "vwcZ<Esc>", "vld", "v2aw<Esc>x",
    "<C-v>jlld", "<C-v>jlly$p", "<C-v>jjIZ<Esc>", "<C-v>jjlAZ<Esc>", "<C-v>jllcZ<Esc>", "<C-v>j$AZ<Esc>", "<C-v>jlU",
    "vl<Esc>gvd", "Vj<lt>", "Vy", "Vyp", "yiw$p", "3x.", "ddkP", "Aab<BS><BS>c<Esc>.", "O<BS><Esc>", "gqq", "Jx.",
  },
  increment = {
    "<C-a>", "<C-x>", "5<C-a>", "20<C-x>", "<C-a>.", "3<C-x>w<C-a>",
  },
  sentences = {
    ")", "2)", "3)", "(", "2(", ")(", "d)", "d(", "c)Z<Esc>", "y)P", "v)d", "jj)", "G((",
  },
  lines = {
    "_", "3_", "g_", "2g_", "d_", "2d_", "dg_", "cg_Z<Esc>", "y_p", "vg_d", "j_", "$g_", "c_Z<Esc>",
    "A<C-o>0X<Esc>", "i<C-o>wY<Esc>", "A<C-o>dbZ<Esc>", "i<C-o>$!<Esc>", "A<C-o>hQ<Esc>", "i<C-o>pQ<Esc>", "ywi<C-o>PQ<Esc>",
    "i<C-o>AQ<Esc>", "a1<C-o>b2<Esc>", "ix<C-o>jy<Esc>", "i<C-o>2lZ<Esc>",
    "gi1<Esc>0gi2<Esc>", "iab<Esc>0gi!<Esc>",
  },
  substitution = {
    ":s/\\(\\w\\+\\) \\(\\w\\+\\)/\\2 \\1/<CR>", ":%s/\\(o\\|e\\)/[\\1]/g<CR>", ":%s/[a-z]\\{3,4}/N/g<CR>",
    ":%s/l\\{2}/LL/g<CR>", ":%s/\\(\\w\\)\\{1,}/<lt>\\0>/g<CR>", ":%s/\\(one\\|two\\|line\\)\\>/X/g<CR>",
    ":%s/\\(a\\(l\\)\\)/\\2\\1/g<CR>", ":%s/e\\{,2}x\\?/-/<CR>",
    "/\\(two\\|here\\)<CR>x", "/e\\{2}\\|o\\{1,}<CR>x", "/\\(th\\)\\+<CR>x", ":s/e/E/g<CR>j&", ":s/e/E/g<CR>G&", ":s/o/0/<CR>g&", ":%s/e/E/<CR>&",
  },
  macros = {
    "qaxq\"ap", "qaiZ<Esc>q\"ap", "qawwq\"ap", "qaxqqAxq@a", "qaA!<Esc>q2@a", "qaddq\"ap", "qaxq@au", "qaifoo<CR><Esc>q\"ap",
    "qqdwq@q@@",
  },
  registers = {
    "\"ay$j@a<Esc>", "\"ayyj@a<Esc>", "0\"ayej@a<Esc>", "\"ayyj2@a<Esc>",
  },
  formatting = {
    ":set tw=20<CR>gqq", ":set tw=20<CR>gqj", ":set tw=20<CR>gggqG", ":set tw=30<CR>gqip", ":set tw=20<CR>Vjgq",
  },
  columns = {
    "j", "jj", "3j", "jjj", "$jj", "4|", "j4|", "fcj", "lljjj", "Gkkk",
    "<C-v>jd", "<C-v>jld", "<C-v>jjld", "<C-v>3jld", "<C-v>jlly$p", "<C-v>jllygg$p", "<C-v>jjIZ<Esc>", "<C-v>jlAZ<Esc>",
    "<C-v>jlcZ<Esc>", "<C-v>jjlr.", "<C-v>jjlU", "ll<C-v>jjd", "j<C-v>jjld", "ywj<C-v>jjdP", "<C-v>jjyGp", "<C-v>jjy3jlP",
  },
  repeating = {
    "dw.", "x3.", "cwZ<Esc>w.", "AZ<Esc>j.", "dd.", ">>.", "iZ<Esc>..", "diwwP.", "qqxjq@q", "qqA;<Esc>jq2@q", "qadwwq@a@@",
    "xu", "ddu", "cwZ<Esc>u", "xxu<C-r>", "3xu", "ma2jd'a", "maj0y`aP", "Vy2jp",
    ":s/e/E/<CR>", ":%s/e/E/g<CR>", ":2,3s/[a-z]\\+/W/<CR>", ":%s/\\<lt>t/T/g<CR>", ":2<CR>", ":2d<CR>", ":%s/o/<lt>&>/g<CR>",
  },
}

local known_differences = {
  ["columns <C-v>jjy3jlP ab|cdefgh"] = "a yanked tab is measured where it lands, not where it was taken",
}

local function place(before)
  local marked = before:find("|", 1, true)
  local content = before:sub(1, marked - 1) .. before:sub(marked + 1)
  local head = before:sub(1, marked - 1)
  local row = select(2, head:gsub("\n", "")) + 1
  local column = #head:match("[^\n]*$")
  return content, row, column
end

local function run(before, keys, family)
  local content, row, column = place(before)
  vim.cmd("enew!")
  vim.cmd("setlocal expandtab shiftwidth=4 tabstop=4 buftype=nofile")
  vim.go.textwidth = 0
  vim.bo.textwidth = 0
  if family == "formatting" then
    vim.cmd([[setlocal comments=fb:*,fb:-,fb:+,n:> formatoptions+=tcqln]])
    vim.bo.formatlistpat = [[^\s*\d\+\.\s\+\|^\s*[-*+]\s\+]]
  end
  for _, name in ipairs({ '"', "a", "q", "0", "1", "2", "-" }) do
    vim.fn.setreg(name, "")
  end
  vim.fn.setreg("/", "")
  local ending = content:sub(-1) == "\n"
  if ending then content = content:sub(1, -2) end
  vim.bo.undolevels = -1
  vim.api.nvim_buf_set_lines(0, 0, -1, false, vim.split(content, "\n", { plain = true }))
  vim.bo.undolevels = 1000
  vim.api.nvim_win_set_cursor(0, { row, column })
  local typed = vim.api.nvim_replace_termcodes(keys, true, true, true)
  pcall(vim.api.nvim_feedkeys, typed, "xt", false)
  local cursor = vim.api.nvim_win_get_cursor(0)
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local line = lines[cursor[1]]
  lines[cursor[1]] = line:sub(1, cursor[2]) .. "|" .. line:sub(cursor[2] + 1)
  local result = table.concat(lines, "\n")
  if ending then result = result .. "\n" end
  return result
end

local function quoted(text)
  return '"' .. text:gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("%$([%a_{])", "$$%1"):gsub("\n", "\\n") .. '"'
end

local directory = assert(arg[1])
local names = vim.tbl_keys(families)
table.sort(names)

for _, family in ipairs(names) do
  local output = assert(io.open(directory .. "/neovim_" .. family .. "_tests.blood", "w"))
  output:write("namespace vim\n")
  local rows = {}
  for _, keys in ipairs(families[family]) do
    for _, before in ipairs(samples[family] or texts) do
      if not known_differences[family .. " " .. keys .. " " .. before:match("[^\n]*")] then
        rows[#rows + 1] = "    check_case(" .. quoted(before) .. ", " .. quoted(keys) .. ", " .. quoted(run(before, keys, family)) .. ")"
      end
    end
  end
  for first = 1, #rows, 40 do
    output:write("\ntest \"" .. family .. " as Neovim does, group " .. math.floor(first / 40) + 1 .. "\" {\n")
    for index = first, math.min(first + 39, #rows) do
      output:write(rows[index] .. "\n")
    end
    output:write("}\n")
  end
  output:close()
end
vim.cmd("qa!")

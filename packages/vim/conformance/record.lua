local texts = {
  "|one two three",
  "one tw|o, three.four five",
  "  alpha beta\n|gamma (delta [epsilon] zeta)\n\n  eta \"theta iota\" kappa",
  "first line.\nsecond |line here. And more! yes?\n  third line\n\nfourth paragraph\nlast",
  "fn x() {\n    a|b(c, d);\n}\n",
  "a|b\n\ncd\nefgh\n\n\nij",
  "x = é|汉 + 'q' and `b` <p><i>t</i></p>",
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
  repeating = {
    "dw.", "x3.", "cwZ<Esc>w.", "AZ<Esc>j.", "dd.", ">>.", "iZ<Esc>..", "diwwP.", "qqxjq@q", "qqA;<Esc>jq2@q", "qadwwq@a@@",
    "xu", "ddu", "cwZ<Esc>u", "xxu<C-r>", "3xu", "ma2jd'a", "maj0y`aP", "Vy2jp",
    ":s/e/E/<CR>", ":%s/e/E/g<CR>", ":2,3s/[a-z]\\+/W/<CR>", ":%s/\\<lt>t/T/g<CR>", ":2<CR>", ":2d<CR>", ":%s/o/<lt>&>/g<CR>",
  },
}

local function place(before)
  local marked = before:find("|", 1, true)
  local content = before:sub(1, marked - 1) .. before:sub(marked + 1)
  local head = before:sub(1, marked - 1)
  local row = select(2, head:gsub("\n", "")) + 1
  local column = #head:match("[^\n]*$")
  return content, row, column
end

local function run(before, keys)
  local content, row, column = place(before)
  vim.cmd("enew!")
  vim.cmd("setlocal expandtab shiftwidth=4 tabstop=4 buftype=nofile")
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
    for _, before in ipairs(texts) do
      rows[#rows + 1] = "    check_case(" .. quoted(before) .. ", " .. quoted(keys) .. ", " .. quoted(run(before, keys)) .. ")"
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

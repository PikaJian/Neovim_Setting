local function augroup(name)
  return vim.api.nvim_create_augroup("lazyvim_" .. name, { clear = true })
end


-- C/C++ specific settings
-- autocmd FileType c,cpp,cc  set cindent comments=sr:/*,mb:*,el:*/,:// cino=>s,e0,n0,f0,{0,}0,^-1s,:0,=s,g0,h1s,p2,t0,+2,(2,)20,*30

--[[

vim.api.nvim_create_autocmd("FileType", {
  pattern = {"c", "cpp", "cc"},
  callback = function()
    -- 设置 cindent
    vim.opt.cindent = true
    -- 设置 comments 选项
    vim.opt.comments = "sr:/*,mb:*,el:*/,://"
    -- 设置 cinoptions
    vim.opt.cinoptions = ">s,e0,n0,f0,{0,}0,^-1s,:0,=s,g0,h1s,p2,t0,+2,(2,)20,*30"
  end
})

]]


-- callback return true to remove autocmd
-- auto reload vimrc when editing it
--
vim.api.nvim_create_autocmd('BufWritePost', {
  pattern = { '.vimrc' },
  callback = function()
    vim.api.nvim_command("source ~/.vimrc")
    return true
  end
})

vim.api.nvim_create_autocmd('FileType', {
  pattern = { 'vim', 'lua' },
  callback = function()
    vim.opt_local.ts = 2
    vim.opt_local.sw = 2
    vim.opt_local.sts= 0
    vim.opt_local.expandtab = true
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  pattern = { '*' },
  callback = function()
    vim.opt.formatoptions = vim.opt.formatoptions - { 'o' }
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  pattern = { 'c', 'cpp', 'sh', 'make'},
  callback = function()
    -- vim.api.nvim_set_hl(0, 'Pmenu', { ctermfg = 7, ctermbg = 236 })
    -- vim.api.nvim_set_hl(0, 'PmenuSel', { ctermfg = 'white', ctermbg = 32 })
    if vim.fn.has("linux") == 1 then
      -- vim.opt_local.expandtab = false
    end
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  pattern = { 'Makefile' },
  callback = function()
    vim.o.expandtab = false
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  group = augroup("qf"),
  pattern = 'qf',
  callback = function ()
    vim.o.buflisted = false
  end
})

vim.api.nvim_create_autocmd('FileType', {
  pattern = { '*.scss' },
  callback = function ()
    vim.o.filetype = 'scss.css'
  end
})

vim.api.nvim_create_autocmd('FileType', {
  pattern = { '*.sass' },
  callback = function ()
    vim.o.filetype = 'sass.css'
  end
})


vim.api.nvim_create_autocmd('filetype', {
  pattern = { 'javascript' },
  callback = function ()
    vim.opt_local.ts = 2
    vim.opt_local.sw = 2
    vim.opt_local.sts= 0
    vim.opt_local.expandtab = true
  end
})

-- Restore cursor to file position in previous editing session
vim.api.nvim_create_autocmd("BufReadPost", {
  pattern = "*",
  callback = function()
    local mark_line = vim.fn.line("'\"")
    local last_line = vim.fn.line("$")
    if mark_line > 0 and mark_line <= last_line then
      -- 跳转到标记位置
      -- ! means no remap, nvim-bqf issue
      vim.cmd("normal! '\"")
    else
      -- 跳转到文件末尾
      -- vim.cmd("normal $")
      vim.cmd("normal! G")
    end
  end
})

-- Automatically open, but do not go to (if there are errors) the quickfix /
-- location list window, or close it when is has become empty.
--
-- Note: Must allow nesting of autocmds to enable any customizations for quickfix
-- buffers.
-- Note: Normally, :cwindow jumps to the quickfix window if the command opens it
-- (but not if it's already open). However, as part of the autocmd, this doesn't
-- seem to happen.



-- cwindow make bqf error
-- 对于不以 "l" 开头的快速修复命令后执行的操作
vim.api.nvim_create_autocmd("QuickFixCmdPost", {
  pattern = "[^l]*",
  nested = true,
  callback = function()
    vim.cmd("cwindow")
  end
})

-- 对于以 "l" 开头的快速修复命令后执行的操作
vim.api.nvim_create_autocmd("QuickFixCmdPost", {
  pattern = "l*",
  nested = true,
  callback = function()
    vim.cmd("lwindow")
  end
})

if vim.fn.executable('tmux') == 1 then
  vim.api.nvim_create_autocmd({"BufReadPost", "FileReadPost", "BufNewFile"}, {
    pattern = "*",
    callback = function()
      -- 获取当前文件的目录名
      local dirname = vim.fn.expand("%:p:h")
      local tmux_cmd = "tmux rename-window " .. dirname
      -- print(tmux_cmd)
      -- 拼接并执行 tmux 命令
      vim.fn.system(tmux_cmd)
    end
  })
end

-- 在 terminal buffer（例如 Claude Code 視窗）複製時，去掉 TUI 排版留下的空白：
--   * 每行行尾的空白
--   * 共同的縮排（charwise 選取時第一行通常從文字中間開始，所以只看第 2 行之後）
vim.api.nvim_create_autocmd("TextYankPost", {
  group = augroup("terminal_yank_trim"),
  callback = function()
    local ev = vim.v.event
    if ev.operator ~= "y" or vim.bo.buftype ~= "terminal" then
      return
    end
    local lines = vim.deepcopy(ev.regcontents)
    if #lines < 2 then
      return
    end
    local regtype = ev.regtype
    local first = (regtype == "v") and 2 or 1

    for i, l in ipairs(lines) do
      lines[i] = l:gsub("%s+$", "")
    end

    local min_indent
    for i = first, #lines do
      if lines[i] ~= "" then
        local n = #lines[i]:match("^ *")
        min_indent = min_indent and math.min(min_indent, n) or n
      end
    end
    if min_indent and min_indent > 0 then
      for i = first, #lines do
        lines[i] = lines[i]:sub(min_indent + 1)
      end
    end

    local regs = { ev.regname ~= "" and ev.regname or '"' }
    local cb = vim.o.clipboard
    if ev.regname == "" then
      if cb:find("unnamedplus") then
        table.insert(regs, "+")
      elseif cb:find("unnamed") then
        table.insert(regs, "*")
      end
    end
    vim.schedule(function()
      for _, r in ipairs(regs) do
        vim.fn.setreg(r, lines, regtype)
      end
    end)
  end,
})

-- terminal buffer 裡用滑鼠拖曳選取，放開滑鼠就直接複製（像一般終端機一樣），
-- 會經過上面的 terminal_yank_trim 去掉多餘空白後再進剪貼簿
vim.api.nvim_create_autocmd("TermOpen", {
  group = augroup("terminal_mouse_yank"),
  callback = function(ev)
    vim.keymap.set("x", "<LeftRelease>", "<LeftRelease>y", {
      buffer = ev.buf,
      desc = "Yank mouse selection",
    })
  end,
})

local opt = vim.opt

vim.g.mapleader = " "
vim.g.maplocalleader = " "

opt.number = true
opt.relativenumber = true
opt.mouse = "a"
opt.clipboard = "unnamedplus"

-- WSL has no Linux clipboard: go through the Windows one.
if vim.fn.has("wsl") == 1 then
  local paste = {
    "powershell.exe", "-NoProfile", "-Command",
    '[Console]::Out.Write($(Get-Clipboard -Raw).ToString().Replace("`r", ""))',
  }
  vim.g.clipboard = {
    name = "wsl",
    copy = { ["+"] = "clip.exe", ["*"] = "clip.exe" },
    paste = { ["+"] = paste, ["*"] = paste },
    cache_enabled = 0,
  }
end
opt.swapfile = false
opt.backup = false
opt.undofile = true

opt.tabstop = 2
opt.shiftwidth = 2
opt.softtabstop = 2
opt.expandtab = true
opt.smartindent = true

opt.ignorecase = true
opt.smartcase = true

opt.scrolloff = 4
opt.signcolumn = "yes"
opt.termguicolors = true
opt.splitright = true
opt.splitbelow = true

opt.wildignore:append({ "*/node_modules/*", "*/.git/*", "*/vendor/*" })

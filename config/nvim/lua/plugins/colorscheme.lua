-- Neovim asks the terminal for its background colour and keeps vim.o.background
-- in sync, so following the macOS appearance is a matter of reacting to that.
-- flexoki has both variants; synthweave is dark-only, hence the pairing.
-- LazyVim calls opts.colorscheme when it is a function and expects it to load
-- the scheme itself, so this applies rather than returns.
local function apply_scheme()
  local want = vim.o.background == "dark" and "synthweave" or "flexoki"
  -- Bail if it is already loaded: a colorscheme can set 'background' itself,
  -- which re-fires the autocmd below and otherwise loops forever.
  if vim.g.colors_name ~= want then
    vim.cmd.colorscheme(want)
  end
end

return {
  -- Dark half of the pair; the light half is flexoki below.
  {
    "samharju/synthweave.nvim",
    priority = 1000,
    lazy = false,
    config = function()
      require("synthweave").setup({
        transparent = false,
        overrides = {},
      })
      vim.api.nvim_create_autocmd("OptionSet", {
        pattern = "background",
        group = vim.api.nvim_create_augroup("follow_terminal_background", { clear = true }),
        -- Deferred: loading a colorscheme touches 'background' again, and doing
        -- that from inside the OptionSet handler leaves the scheme half-applied.
        callback = function()
          vim.schedule(apply_scheme)
        end,
      })
    end,
  },
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    lazy = false,
    opts = {
      flavour = "mocha",
    },
  },
  -- Warm paper-white theme matching the Claude desktop / Ghostty Claude palette
  {
    "kepano/flexoki-neovim",
    name = "flexoki",
    priority = 1000,
    lazy = false,
  },
  {
    "LazyVim/LazyVim",
    opts = {
      -- colorscheme = "catppuccin",
      colorscheme = apply_scheme,
    },
  },
}

{ config, pkgs, ... }:

# Managed by home-manager. Do NOT edit ~/.config/nvim/init.lua directly —
# changes will be overwritten on the next `nixos-rebuild switch`.
#
# Rebuild after editing this file:
#   sudo nixos-rebuild switch --flake .#gpu-repair
#
# Cheatsheet: ~/.config/nvim/CHEATSHEET.md

{
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    vimdiffAlias = true;
    withRuby = false;
    withPython3 = false;

    extraPackages = with pkgs; [ wl-clipboard ];

    plugins = with pkgs.vimPlugins; [
      gruvbox-nvim
      nvim-treesitter.withAllGrammars
      nvim-web-devicons
      nvim-tree-lua

      plenary-nvim
      telescope-nvim
      telescope-fzf-native-nvim

      nvim-lspconfig

      nvim-cmp
      cmp-nvim-lsp
      cmp-buffer
      cmp-path
      cmp-cmdline
      luasnip
      cmp_luasnip
      friendly-snippets

      gitsigns-nvim
      vim-fugitive

      lualine-nvim
      which-key-nvim
      comment-nvim
      nvim-surround
      indent-blankline-nvim
      nvim-autopairs
      kitty-scrollback-nvim
    ];

    initLua = ''
      local opt = vim.opt

      vim.o.shell = '/etc/profiles/per-user/empireforge/bin/bash'

      -- Auto-save on focus/buffer loss
      vim.api.nvim_create_autocmd({"BufLeave", "FocusLost", "InsertLeave"}, {
        pattern = "*",
        command = "silent! wa",
      })

      opt.number         = true
      opt.relativenumber = true
      opt.cursorline     = true

      opt.tabstop     = 4
      opt.shiftwidth  = 4
      opt.expandtab   = true
      opt.smartindent = true

      opt.ignorecase = true
      opt.smartcase  = true
      opt.hlsearch   = true

      opt.wrap          = false
      opt.scrolloff     = 8
      opt.sidescrolloff = 8
      opt.termguicolors = true
      opt.background    = "dark"
      opt.signcolumn    = "yes"
      opt.colorcolumn   = "100"

      opt.hidden     = true
      opt.updatetime = 250
      opt.splitbelow = true
      opt.splitright = true
      opt.mouse      = "a"
      opt.undofile   = true

      opt.clipboard = "unnamedplus"
      vim.g.clipboard = {
        name  = "wl-clipboard",
        copy  = { ["+"] = { "wl-copy" }, ["*"] = { "wl-copy" } },
        paste = { ["+"] = { "wl-paste", "--no-newline" }, ["*"] = { "wl-paste", "--no-newline" } },
        cache_enabled = 0,
      }

      vim.g.mapleader      = " "
      vim.g.maplocalleader = " "

      require("gruvbox").setup({
        contrast        = "hard",
        transparent_mode = false,
      })
      vim.cmd("colorscheme gruvbox")

      local map  = vim.keymap.set
      local opts = { noremap = true, silent = true }

      -- Window navigation
      map("n", "<C-h>", "<C-w>h", { desc = "Move to left window" })
      map("n", "<C-j>", "<C-w>j", { desc = "Move to lower window" })
      map("n", "<C-k>", "<C-w>k", { desc = "Move to upper window" })
      map("n", "<C-l>", "<C-w>l", { desc = "Move to right window" })
      map("n", "<C-a>", "ggVG", { desc = "Select all" })

      map("n", "<C-Up>",    ":resize +2<CR>",          { desc = "Increase height" })
      map("n", "<C-Down>",  ":resize -2<CR>",          { desc = "Decrease height" })
      map("n", "<C-Left>",  ":vertical resize -2<CR>", { desc = "Decrease width" })
      map("n", "<C-Right>", ":vertical resize +2<CR>", { desc = "Increase width" })

      map("v", "<A-j>", ":m .+1<CR>==", opts)
      map("v", "<A-k>", ":m .-2<CR>==", opts)
      map("v", "<", "<gv", opts)
      map("v", ">", ">gv", opts)

      map("n", "<Tab>",     ":bnext<CR>",     { desc = "Next buffer" })
      map("n", "<S-Tab>",   ":bprevious<CR>", { desc = "Previous buffer" })
      map("n", "<leader>x", ":bdelete<CR>",   { desc = "Close buffer" })

      map("n", "<leader>ff", ":Telescope find_files<CR>", { desc = "Find files" })
      map("n", "<leader>fg", ":Telescope live_grep<CR>",  { desc = "Search text in files" })
      map("n", "<leader>fb", ":Telescope buffers<CR>",    { desc = "Browse open buffers" })
      map("n", "<leader>fh", ":Telescope help_tags<CR>",  { desc = "Search help" })
      map("n", "<leader>fr", ":Telescope oldfiles<CR>",   { desc = "Recent files" })
      map("n", "<leader>fc", ":Telescope commands<CR>",   { desc = "Browse commands" })

      map("n", "<leader>e", ":NvimTreeToggle<CR>", { desc = "Toggle file explorer" })

      map("n", "<leader>gg", ":Git<CR>",       { desc = "Git status" })
      map("n", "<leader>gb", ":Git blame<CR>", { desc = "Git blame" })
      map("n", "<leader>gd", ":Git diff<CR>",  { desc = "Git diff" })
      map("n", "<leader>gl", ":Git log<CR>",   { desc = "Git log" })
      map("n", "<leader>gp", ":Git push<CR>",  { desc = "Git push" })

      map("n", "<leader>w",  ":w<CR>",   { desc = "Save file" })
      map("n", "<leader>q",  ":q<CR>",   { desc = "Quit" })
      map("n", "<leader>Q",  ":qa!<CR>", { desc = "Quit all (discard changes)" })
      map("n", "<leader>wq", ":wq<CR>",  { desc = "Save and quit" })

      map("n", "<leader>t", ":split | terminal<CR>", { desc = "Open terminal (split)" })
      map("t", "<Esc>",     "<C-\\><C-n>",           opts)

      map("n", "<leader>d",  vim.diagnostic.open_float,      { desc = "Show diagnostic popup" })
      map("n", "[d",         vim.diagnostic.goto_prev,       { desc = "Previous diagnostic" })
      map("n", "]d",         vim.diagnostic.goto_next,       { desc = "Next diagnostic" })
      map("n", "<leader>dl", ":Telescope diagnostics<CR>",   { desc = "List all diagnostics" })

      map("n", "<leader>/", ":nohlsearch<CR>", { desc = "Clear search highlight" })
      map("n", "<leader>?", ":WhichKey<CR>",   { desc = "Show all keybindings" })

      vim.api.nvim_create_autocmd("FileType", {
        callback = function(args)
          pcall(vim.treesitter.start, args.buf)
        end,
      })

      require("telescope").setup({
        defaults = {
          layout_strategy = "horizontal",
          layout_config   = { preview_width = 0.55 },
          mappings = { i = { } },
        },
      })
      require("telescope").load_extension("fzf")

      require("nvim-tree").setup({
        view = { width = 30, side = "left" },
        renderer = {
          group_empty = true,
          icons = { show = { file = true, folder = true, git = true } },
        },
        filters = { dotfiles = false, git_ignored = false },
        git = { enable = true },
        actions = { open_file = { quit_on_open = false } },
      })

      require("lualine").setup({
        options = {
          theme                = "gruvbox",
          section_separators   = "",
          component_separators = "|",
          globalstatus         = true,
        },
        sections = {
          lualine_a = { "mode" },
          lualine_b = { "branch", "diff", "diagnostics" },
          lualine_c = { { "filename", path = 1 } },
          lualine_x = { "encoding", "fileformat", "filetype" },
          lualine_y = { "progress" },
          lualine_z = { "location" },
        },
      })

      require("gitsigns").setup({
        signs = {
          add    = { text = "+" },
          change = { text = "~" },
          delete = { text = "_" },
        },
        on_attach = function(bufnr)
          local gs = package.loaded.gitsigns
          local function bmap(mode, lhs, rhs, desc)
            map(mode, lhs, rhs, { buffer = bufnr, desc = desc })
          end
          bmap("n", "]h", gs.next_hunk,         "Next git hunk")
          bmap("n", "[h", gs.prev_hunk,         "Previous git hunk")
          bmap("n", "<leader>hs", gs.stage_hunk,      "Stage hunk")
          bmap("n", "<leader>hr", gs.reset_hunk,      "Reset hunk")
          bmap("n", "<leader>hS", gs.stage_buffer,    "Stage entire buffer")
          bmap("n", "<leader>hp", gs.preview_hunk,    "Preview hunk diff")
          bmap("n", "<leader>hb", gs.blame_line,      "Blame line")
        end,
      })

      local wk = require("which-key")
      wk.setup({ delay = 400 })
      wk.add({
        { "<leader>f", group = "Find / Files" },
        { "<leader>g", group = "Git" },
        { "<leader>h", group = "Git Hunks" },
        { "<leader>d", group = "Diagnostics" },
        { "<leader>l", group = "LSP" },
      })

      require("Comment").setup()
      require("nvim-surround").setup()
      require("ibl").setup({
        indent = { char = "│" },
        scope  = { enabled = true },
      })
      require("nvim-autopairs").setup({ check_ts = true })
      require("kitty-scrollback").setup()

      vim.lsp.config("*", {
        capabilities = require("cmp_nvim_lsp").default_capabilities(),
      })

      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(args)
          local bufnr = args.buf
          local function lmap(keys, func, desc)
            map("n", keys, func, { buffer = bufnr, desc = desc })
          end
          lmap("gd",         vim.lsp.buf.definition,            "Go to definition")
          lmap("gD",         vim.lsp.buf.declaration,           "Go to declaration")
          lmap("gi",         vim.lsp.buf.implementation,        "Go to implementation")
          lmap("gr",         ":Telescope lsp_references<CR>",   "Find all references")
          lmap("K",          vim.lsp.buf.hover,                 "Show hover docs")
          lmap("<leader>lr", vim.lsp.buf.rename,                "Rename symbol")
          lmap("<leader>la", vim.lsp.buf.code_action,           "Code action")
          lmap("<leader>lf", function()
            vim.lsp.buf.format({ async = true })
          end,                                                  "Format file")
          lmap("<leader>ls", ":Telescope lsp_document_symbols<CR>", "Document symbols")
          lmap("<leader>lS", ":Telescope lsp_workspace_symbols<CR>","Workspace symbols")
        end,
      })

      vim.lsp.enable({
        "nil_ls",
        "pyright",
        "clangd",
      })

      vim.diagnostic.config({
        virtual_text     = true,
        signs            = true,
        underline        = true,
        update_in_insert = false,
        severity_sort    = true,
        float = {
          border = "rounded",
          source = "always",
        },
      })

      local cmp     = require("cmp")
      local luasnip = require("luasnip")
      require("luasnip.loaders.from_vscode").lazy_load()

      cmp.setup({
        snippet = {
          expand = function(args) luasnip.lsp_expand(args.body) end,
        },
        mapping = cmp.mapping.preset.insert({
          ["<C-k>"]     = cmp.mapping.select_prev_item(),
          ["<C-j>"]     = cmp.mapping.select_next_item(),
          ["<C-b>"]     = cmp.mapping.scroll_docs(-4),
          ["<C-f>"]     = cmp.mapping.scroll_docs(4),
          ["<C-Space>"] = cmp.mapping.complete(),
          ["<C-e>"]     = cmp.mapping.abort(),
          ["<CR>"]      = cmp.mapping.confirm({ select = true }),
          ["<Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then cmp.select_next_item()
            elseif luasnip.expand_or_jumpable() then luasnip.expand_or_jump()
            else fallback() end
          end, { "i", "s" }),
          ["<S-Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then cmp.select_prev_item()
            elseif luasnip.jumpable(-1) then luasnip.jump(-1)
            else fallback() end
          end, { "i", "s" }),
        }),
        sources = cmp.config.sources({
          { name = "nvim_lsp", priority = 1000 },
          { name = "luasnip",  priority = 750  },
          { name = "buffer",   priority = 500  },
          { name = "path",     priority = 250  },
        }),
        formatting = {
          format = function(entry, item)
            local source_labels = {
              nvim_lsp = "[LSP]",
              luasnip  = "[Snip]",
              buffer   = "[Buf]",
              path     = "[Path]",
            }
            item.menu = source_labels[entry.source.name] or ""
            return item
          end,
        },
        window = {
          completion    = cmp.config.window.bordered(),
          documentation = cmp.config.window.bordered(),
        },
      })

      cmp.setup.cmdline(":", {
        mapping = cmp.mapping.preset.cmdline(),
        sources = { { name = "cmdline" }, { name = "path" } },
      })
      cmp.setup.cmdline("/", {
        mapping = cmp.mapping.preset.cmdline(),
        sources = { { name = "buffer" } },
      })

      local cmp_autopairs = require("nvim-autopairs.completion.cmp")
      cmp.event:on("confirm_done", cmp_autopairs.on_confirm_done())
    '';
  };
}

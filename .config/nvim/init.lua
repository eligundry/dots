-- Local functions {{{
local function t(str)
  return vim.api.nvim_replace_termcodes(str, true, true, true)
end

local function update_hl(group, tbl)
  -- nvim_get_hl returns {} for groups the colorscheme doesn't define (e.g. the
  -- legacy TS* groups under catppuccin), where nvim_get_hl_by_name would throw.
  -- link = false resolves links to the effective attributes, like before.
  local old_hl = vim.api.nvim_get_hl(0, { name = group, link = false })
  local new_hl = vim.tbl_extend("force", old_hl, tbl)
  vim.api.nvim_set_hl(0, group, new_hl)
end

local function git_relative_path(absolute_path)
  local git_root = vim.fn.systemlist("git rev-parse --show-toplevel")[1]
  if git_root and vim.v.shell_error == 0 then
    return absolute_path:gsub("^" .. vim.pesc(git_root) .. "/", "")
  end
  return vim.fn.fnamemodify(absolute_path, ":~:.")
end

local function is_light_theme(colorscheme)
  return string.find(colorscheme:lower(), "light") ~= nil
end

local function apply_light_theme_fixes()
  -- Use base16 palette colors for consistency with the theme
  -- base01 = lighter bg, base08 = red, base0A = yellow, base0C = cyan, base0D = blue, base0B = green
  local bg = vim.g.base16_gui01
  local error_fg = vim.g.base16_gui08
  local warn_fg = vim.g.base16_gui09
  local info_fg = vim.g.base16_gui0D
  local hint_fg = vim.g.base16_gui0C
  local green = vim.g.base16_gui0B
  local red = vim.g.base16_gui08
  local yellow = vim.g.base16_gui0A

  if not bg then
    return
  end

  -- Fix tiny-inline-diagnostic backgrounds for light themes
  vim.api.nvim_set_hl(0, "TinyInlineDiagnosticVirtualTextError", { bg = bg, fg = error_fg })
  vim.api.nvim_set_hl(0, "TinyInlineDiagnosticVirtualTextWarn", { bg = bg, fg = warn_fg })
  vim.api.nvim_set_hl(0, "TinyInlineDiagnosticVirtualTextInfo", { bg = bg, fg = info_fg })
  vim.api.nvim_set_hl(0, "TinyInlineDiagnosticVirtualTextHint", { bg = bg, fg = hint_fg })

  -- Fix diff highlights for git mergetool
  vim.api.nvim_set_hl(0, "DiffAdd", { bg = bg, fg = green })
  vim.api.nvim_set_hl(0, "DiffChange", { bg = bg, fg = yellow })
  vim.api.nvim_set_hl(0, "DiffDelete", { bg = bg, fg = red })
  vim.api.nvim_set_hl(0, "DiffText", { bg = bg, fg = info_fg, bold = true })
end

local solarized_opts = { transparent = { enabled = true } }

-- theme: the table ~/.local/share/base16-theme.lua returns (written by the fish
-- theme commands): { neovim = <colorscheme>, background = ?, solarized = ? }
local function set_colorscheme(theme)
  local colorscheme = theme.neovim
  -- Colorschemes that pick their flavor from 'background' (solarized) get it
  -- from the theme file. nvim-base16 never sets 'background', so keep it dark
  -- (as always) for those. catppuccin sets it from the flavor, and switches
  -- flavor when it changes, so forcing dark afterwards would turn latte into mocha.
  if theme.background then
    vim.o.background = theme.background
  elseif not colorscheme:match("^catppuccin") then
    vim.o.background = "dark"
  end
  -- solarized.nvim merges setup() into its saved config, so always pass palette
  -- and variant, or switching back from selenized/autumn would keep them.
  if colorscheme == "solarized" then
    require("solarized").setup(vim.tbl_deep_extend("force", solarized_opts, {
      palette = "solarized",
      variant = "winter",
    }, theme.solarized or {}))
  end
  vim.cmd.colorscheme(colorscheme)
  vim.api.nvim_set_hl(0, "Normal", { bg = "NONE", ctermbg = "NONE" })
  vim.api.nvim_set_hl(0, "NormalNC", { bg = "NONE", ctermbg = "NONE" })

  if is_light_theme(colorscheme) then
    apply_light_theme_fixes()
  end
end

-- Define a function to conditionally import a module by absolute path
local function require_module_by_path(module_path)
  local status, module = pcall(dofile, module_path)
  if status then
    return module
  else
    return nil
  end
end

local function yadm_files()
  return vim.fn.systemlist('yadm list | awk \'!/\\.local\\/share\\/dots/ {print ENVIRON["HOME"] "/" $0}\'')
end
-- }}}

-- lazy.nvim {{{
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable", -- latest stable release
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

-- Set <Leader> to be comma
vim.g.mapleader = ","

-- Providers: disable unused ones, point python3 at a dedicated venv with pynvim
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.python3_host_prog = vim.fn.expand("~/.local/share/nvim/venv/bin/python")

-- Expose luarocks --local installs (e.g. jsregexp for luasnip) to the Lua loader
do
  local luarocks_share = vim.fn.expand("~/.luarocks/share/lua/5.1")
  local luarocks_lib = vim.fn.expand("~/.luarocks/lib/lua/5.1")
  package.path = package.path .. ";" .. luarocks_share .. "/?.lua;" .. luarocks_share .. "/?/init.lua"
  package.cpath = package.cpath .. ";" .. luarocks_lib .. "/?.so"
end

-- Register filetypes that LSP configs reference but nvim doesn't detect by default
vim.filetype.add({
  extension = {
    gotmpl = "gotmpl",
    tmpl = "gotmpl",
    gohtml = "gohtml",
    gohtmltmpl = "gohtmltmpl",
    mdx = "mdx",
    hbs = "hbs",
    handlebars = "hbs",
    ejs = "ejs",
    erb = "erb",
    jade = "jade",
    pug = "jade",
    slim = "slim",
    leaf = "leaf",
    njk = "njk",
    razor = "razor",
    cshtml = "aspnetcorerazor",
    re = "reason",
    pcss = "postcss",
    postcss = "postcss",
    sss = "sugarss",
  },
  filename = {
    ["docker-compose.yml"] = "yaml.docker-compose",
    ["docker-compose.yaml"] = "yaml.docker-compose",
    ["compose.yml"] = "yaml.docker-compose",
    ["compose.yaml"] = "yaml.docker-compose",
    [".gitlab-ci.yml"] = "yaml.gitlab",
  },
  pattern = {
    [".*/templates/.*%.ya?ml"] = "yaml.helm-values",
    [".*%.html%.eex"] = "html-eex",
    [".*%.html%.django"] = "django-html",
    [".*%.njk"] = "nunjucks",
    [".*%.nunjucks"] = "nunjucks",
    [".*%.edge"] = "edge",
    [".*%.astro%.md"] = "astro-markdown",
  },
})

require("lazy").setup(
  -- Plugins {{{
  {
    -- Editor & GUI Improvements {{{
    "mhinz/vim-startify",
    "djoshea/vim-autoread",
    "gpanders/editorconfig.nvim", -- supposedly, nvim supports editorconfig natively, but I cannot get it to work _just_ right
    "nvim-tree/nvim-web-devicons",
    {
      -- Inline images via the kitty graphics protocol (Ghostty supports it).
      -- Works inside tmux thanks to `allow-passthrough on` in ~/.tmux.conf.
      -- Needs ImageMagick (`magick`) to convert non-PNG formats.
      "folke/snacks.nvim",
      lazy = false,
      priority = 900,
      opts = {
        image = {
          enabled = true,
          doc = {
            enabled = true,
            inline = true, -- render images in place in markdown etc.
            float = true, -- show image under cursor in a float when not inline
            max_width = 80,
            max_height = 40,
          },
        },
      },
      keys = {
        {
          "<leader>ii",
          function()
            Snacks.image.hover()
          end,
          desc = "Snacks: show image under cursor",
        },
      },
    },
    {
      "seanbreckenridge/yadm-git.vim",
      dependencies = {
        "tpope/vim-fugitive",
        "mhinz/vim-startify",
      },
      -- If neovim is opened in the home directory OR a file tracked by YADM,
      -- scope all Telescope operations to YADM files, as that's what I probably
      -- want.
      config = function()
        local yadm_telescope_mappings = function()
          local telescope = require("telescope.builtin")
          local yadm_file_search = function()
            return telescope.find_files({
              search_dirs = yadm_files(),
            })
          end
          local yadm_live_grep = function()
            return telescope.live_grep({
              search_dirs = yadm_files(),
            })
          end

          vim.keymap.set("n", "<c-p>", yadm_file_search, {
            buffer = true,
            desc = "Telescope: yadm scoped fuzzy find files",
          })
          vim.keymap.set("n", "<leader>ff", yadm_file_search, {
            buffer = true,
            desc = "Telescope: yadm scoped fuzzy find files",
          })
          vim.keymap.set("n", "<leader>fg", yadm_live_grep, {
            buffer = true,
            desc = "Telescope: yadm scoped live grep",
          })
        end

        vim.api.nvim_create_autocmd("BufEnter", {
          pattern = yadm_files(),
          callback = yadm_telescope_mappings,
        })

        vim.api.nvim_create_autocmd("FileType", {
          pattern = "startify",
          callback = function()
            if vim.loop.cwd() == vim.fn.expand("~") then
              yadm_telescope_mappings()
            end
          end,
        })
      end,
    },
    {
      -- Provides catppuccin-{latte,frappe,macchiato,mocha}, selected via the
      -- `catppuccin` fish function. These colorscheme plugins load before
      -- nvim-base16, which applies whichever colorscheme
      -- ~/.local/share/base16-theme.lua names.
      "catppuccin/nvim",
      name = "catppuccin",
      lazy = false,
      priority = 1000,
      opts = {
        transparent_background = true,
        integrations = { gitsigns = true, nvimtree = true, telescope = true, cmp = true },
      },
    },
    {
      -- `nord` colorscheme, selected via the `nord` fish function.
      "gbprod/nord.nvim",
      lazy = false,
      priority = 1000,
      opts = { transparent = true },
    },
    {
      -- `solarized` colorscheme, selected via the `solarized` fish function,
      -- which also sets 'background' to pick light or dark.
      "maxmx03/solarized.nvim",
      lazy = false,
      priority = 1000,
      -- Options live in solarized_opts; set_colorscheme calls setup().
      config = false,
    },
    {
      -- `dracula` colorscheme, selected via the `dracula` fish function.
      "Mofiqul/dracula.nvim",
      lazy = false,
      priority = 1000,
      opts = { transparent_bg = true },
    },
    {
      "RRethy/nvim-base16",
      lazy = false,
      config = function()
        local local_base16_theme = require_module_by_path(vim.fn.expand("~/.local/share/base16-theme.lua"))

        local current_theme = local_base16_theme or { neovim = "base16-default-dark" }
        set_colorscheme(current_theme)

        vim.api.nvim_create_autocmd("FocusGained", {
          pattern = "*",
          callback = function()
            local updated_theme = require_module_by_path(vim.fn.expand("~/.local/share/base16-theme.lua"))

            -- Compare the whole table: solarized flavors share one colorscheme name.
            if updated_theme and not vim.deep_equal(updated_theme, current_theme) then
              current_theme = updated_theme
              set_colorscheme(updated_theme)

              -- Refresh Lualine statusline to match updated theme
              require("lualine").setup({ theme = "auto" })
            end
          end,
          desc = "base16: Update colorscheme if the terminal's theme has changed",
        })
      end,
    },
    {
      "lewis6991/gitsigns.nvim",
      tag = "release",
      opts = {
        -- Make gitsigns work for yadm-managed dotfiles (work tree = $HOME)
        worktrees = {
          { toplevel = vim.env.HOME, gitdir = vim.env.HOME .. "/.local/share/yadm/repo.git" },
        },
      },
    },
    {
      "nvim-lualine/lualine.nvim",
      config = true,
      opts = { theme = "base16" },
    },
    {
      "nvim-tree/nvim-tree.lua",
      cmd = { "NvimTreeToggle", "NvimTreeFocus", "NvimTreeFindFile", "NvimTreeCollapse" },
      keys = function()
        local api = require("nvim-tree.api")

        return {
          { "<leader>nt", "<cmd>NvimTreeToggle<CR>", mode = "n", desc = "nvim-tree: toggle" },
          { "s", api.node.open.horizontal, ft = "NvimTree", desc = "nvim-tree: Open: Horizontal Split " },
          { "v", api.node.open.vertical, ft = "NvimTree", desc = "nvim-tree: Open: Horizontal Split " },
        }
      end,
      config = function(plugin, opts)
        require("nvim-tree").setup(opts)
        update_hl("NvimTreeSpecialFile", { underline = false })
      end,
      -- opts = {
      --   view = {
      --     mappings = {
      --       list = {
      --         { key = "u", action = "dir_up" },
      --         { key = "s", action = "split" },
      --         { key = "v", action = "vsplit" },
      --         { key = "t", action = "tabnew" },
      --         { key = "x", action = "close_node" },
      --         { key = "r", action = "refresh" },
      --         { key = "R", action = "rename" },
      --         { key = "c", action = "cd" },
      --       },
      --     },
      --   },
      -- },
    },
    {
      "lambdalisue/suda.vim",
      event = "FileChangedRO",
      init = function()
        vim.api.nvim_create_autocmd("FileChangedRO", {
          pattern = "*",
          command = "nnoremap <buffer> <Leader>s :w suda://%<CR>",
          desc = "Use SudoWrite on read only files",
        })
      end,
    },
    {
      "windwp/nvim-autopairs",
      event = "InsertEnter",
      config = function()
        require("nvim-autopairs").setup()

        -- Make cmp work with nvim-autopairs
        -- https://github.com/windwp/nvim-autopairs/blob/ae5b41ce880a6d850055e262d6dfebd362bb276e/README.md#you-need-to-add-mapping-cr-on-nvim-cmp-setupcheck-readmemd-on-nvim-cmp-repo
        local cmp = require("cmp")
        local cmp_autopairs = require("nvim-autopairs.completion.cmp")
        cmp.event:on("confirm_done", cmp_autopairs.on_confirm_done())
      end,
    },
    {
      "kevinhwang91/nvim-fundo", -- Better persistent undo
      config = function()
        require("fundo").install()
      end,
    },
    -- }}}
    -- Searching {{{
    {
      "bronson/vim-visual-star-search",
      keys = { { "*", mode = "v" }, { "#", mode = "v" } },
    },
    {
      "nvim-telescope/telescope.nvim",
      branch = "master",
      dependencies = {
        "nvim-lua/plenary.nvim",
      },
      cmd = { "Telescope" },
      keys = function()
        local builtin = require("telescope.builtin")
        return {
          { "<c-p>", builtin.find_files, mode = "n", desc = "telescope: Fuzzy find files" },
          { "<leader>ff", builtin.find_files, mode = "n", desc = "telescope: Fuzzy find files" },
          { "<leader>fg", builtin.live_grep, mode = "n", desc = "telescope: Live grep" },
          { "<leader>fb", builtin.buffers, mode = "n", desc = "telescope: Browse buffers" },
          { "<leader>fh", builtin.help_tags, mode = "n", desc = "telescope: Browse help" },
          { "<leader>ft", builtin.treesitter, mode = "n", desc = "telescope: Browse Treesitter" },
          { "<leader>td", builtin.diagnostics, mode = "n", desc = "telescope: Diagnostics (quickfix list)" },
        }
      end,
      opts = function()
        local function copy_path(prompt_bufnr)
          local action_state = require("telescope.actions.state")
          local actions = require("telescope.actions")
          local entry = action_state.get_selected_entry()
          if entry and entry.path then
            local rel_path = git_relative_path(entry.path)
            vim.fn.setreg("+", rel_path)
            vim.notify("Copied: " .. rel_path)
          end
          actions.close(prompt_bufnr)
        end

        return {
          defaults = {
            mappings = {
              i = { ["<C-c>"] = copy_path },
              n = { ["<C-c>"] = copy_path },
            },
          },
        }
      end,
    },
    {
      "debugloop/telescope-undo.nvim",
      dependencies = { "nvim-telescope/telescope.nvim" },
      keys = {
        { "<leader>ut", "<cmd>Telescope undo<CR>", mode = "n", desc = "telescope: Undotree" },
      },
      config = function()
        require("telescope").load_extension("undo")
      end,
    },
    {
      "piersolenski/telescope-import.nvim",
      dependencies = { "nvim-telescope/telescope.nvim" },
      keys = {
        { "<leader>fi", "<cmd>Telescope import<CR>", mode = "n", desc = "telescope: Find and insert imports" },
      },
      config = function()
        require("telescope").load_extension("import")
      end,
    },
    {
      "nvim-pack/nvim-spectre",
      dependencies = { "nvim-lua/plenary.nvim" },
      config = true,
      cmd = { "Spectre" },
      keys = {
        { "<leader>fs", '<cmd>lua require("spectre").toggle()<CR>', desc = "Toggle Spectre (find and replace pane)" },
      },
    },
    -- }}}
    -- Treesitter (syntax highlighting and so much more) {{{
    {
      "nvim-treesitter/nvim-treesitter",
      branch = "main",
      build = ":TSUpdate",
      config = function()
        -- nvim-treesitter dropped tmux because upstream moved the generated
        -- parser.c to the `main` branch; register it ourselves.
        vim.api.nvim_create_autocmd("User", {
          pattern = "TSUpdate",
          callback = function()
            require("nvim-treesitter.parsers").tmux = {
              install_info = {
                url = "https://github.com/Freed-Wu/tree-sitter-tmux",
                branch = "main",
                queries = "queries",
              },
            }
          end,
        })

        require("nvim-treesitter").setup()
        require("nvim-treesitter").install({
          "astro",
          "bash",
          "css",
          "diff",
          "fish",
          "gitcommit",
          "go",
          "gomod",
          "gosum",
          "graphql",
          "html",
          "http",
          "ini",
          "javascript",
          "jinja",
          "jsdoc",
          "json",
          "jsx",
          "lua",
          "make",
          "markdown",
          "markdown_inline",
          "nginx",
          "php",
          "python",
          "ruby",
          "rust",
          "scss",
          "sql",
          "swift",
          "tmux",
          "toml",
          "tsx",
          "typescript",
          "vim",
          "vimdoc",
          "xml",
          "yaml",
        })

        vim.api.nvim_create_autocmd("FileType", {
          callback = function(args)
            if args.match == "" then
              return
            end
            pcall(vim.treesitter.start, args.buf)
          end,
        })
      end,
    },
    {
      "windwp/nvim-ts-autotag",
      dependencies = {},
      config = true,
      ft = {
        "html",
        "javascript",
        "typescript",
        "javascriptreact",
        "typescriptreact",
        "svelte",
        "vue",
        "tsx",
        "jsx",
        "rescript",
        "xml",
        "php",
        -- "markdown",
        "astro",
        "glimmer",
        "handlebars",
        "hbs",
      },
    },
    -- }}}
    -- IDE Features (LSP, autocompletion, formatting & linting) {{{
    {
      "neovim/nvim-lspconfig",
      dependencies = {
        {
          "williamboman/mason.nvim",
          config = true,
          opts = { max_concurrent_installers = 10 },
          build = function()
            local ensure_installed = {
              "astro-language-server",
              "bash-language-server",
              "css-lsp",
              "dockerfile-language-server",
              "eslint-lsp",
              "fixjson",
              "goimports",
              "gopls",
              "html-lsp",
              "intelephense",
              "json-lsp",
              "jsonlint",
              "lua-language-server",
              "luacheck",
              "prettier",
              "pyright",
              "shellcheck",
              "stylelint",
              "stylua",
              "tailwindcss-language-server",
              "taplo",
              "typescript-language-server",
              "vim-language-server",
              "write-good",
              "yaml-language-server",
              "yamllint",
            }

            vim.cmd("MasonInstall " .. table.concat(ensure_installed, " "))
          end,
        },
        {
          "williamboman/mason-lspconfig.nvim",
          config = true,
          opts = {
            automatic_install = true,
            ensure_installed = {
              "astro",
              "bashls",
              "cssls",
              "gopls",
              "html",
              "intelephense", -- PHP
              "jsonls",
              "lua_ls",
              "taplo", -- TOML
              "ts_ls", -- Typescript / tsserver
              "vimls",
              "yamlls",
            },
          },
        },
        {
          "Fildo7525/pretty_hover",
          event = "LspAttach",
          opts = {},
        },
        {
          "stevearc/conform.nvim",
          config = true,
          opts = {
            formatters_by_ft = {
              astro = { "prettier" },
              css = { "prettier" },
              go = { "gofmt" },
              html = { "prettier" },
              javascript = { "prettier" },
              javascriptreact = { "prettier" },
              json = { "fixjson", "prettier" },
              jsonc = { "prettier" },
              less = { "prettier" },
              lua = { "stylua" },
              typescript = { "prettier" },
              typescriptreact = { "prettier" },
              yaml = { "prettier" },
            },
            format_on_save = {
              timeout_ms = 500,
              -- lsp_format = "fallback",
            },
          },
        },
      },
      config = function()
        local capabilities = require("cmp_nvim_lsp").default_capabilities()
        local lspconfig = require("lspconfig")
        local mason_lsp = require("mason-lspconfig")
        local lsp_formatting = function(bufnr, isAsync)
          vim.lsp.buf.format({
            async = isAsync,
            bufnr = bufnr,
          })
        end
        local lsp_formatting_augroup = vim.api.nvim_create_augroup("LspFormatting", {})

        local on_attach = function(client, bufnr)
          -- Disables really 💩 syntax highlighting, Treesitter is so much
          -- better
          client.server_capabilities.semanticTokensProvider = nil

          if client:supports_method("textDocument/formatting") then
            vim.api.nvim_clear_autocmds({ group = lsp_formatting_augroup, buffer = bufnr })
            vim.api.nvim_create_autocmd("BufWritePre", {
              group = lsp_formatting_augroup,
              buffer = bufnr,
              callback = function()
                lsp_formatting(bufnr, false)
              end,
            })
          end

          vim.keymap.set("n", "gd", vim.lsp.buf.type_definition, { buffer = bufnr, desc = "Go to type definition" })
          vim.keymap.set("n", "<Leader>ca", vim.lsp.buf.code_action, { buffer = bufnr, desc = "Show code actions" })
          vim.keymap.set("n", "<Leader>RN", vim.lsp.buf.rename, { buffer = bufnr, desc = "Rename symbol" })
          vim.keymap.set("n", "K", vim.lsp.buf.hover, { buffer = bufnr, desc = "Show hover documentation" })
          vim.keymap.set("n", "gD", vim.lsp.buf.declaration, { buffer = bufnr, desc = "Go to declaration" })
          vim.keymap.set("n", "gI", vim.lsp.buf.implementation, { buffer = bufnr, desc = "Go to implementation" })
          vim.keymap.set("n", "gR", vim.lsp.buf.references, { buffer = bufnr, desc = "Find references" })
          -- Remove unused imports
          vim.keymap.set("n", "<Leader>ui", function()
            vim.lsp.buf.code_action({
              context = {
                only = { "source.removeUnused" },
                diagnostics = {},
              },
            })
          end, { buffer = bufnr, desc = "Remove unused imports" })
        end

        vim.lsp.config("*", {
          on_attach = on_attach,
          capabilities = capabilities,
        })

        vim.lsp.config("lua_ls", {
          on_attach = on_attach,
          settings = {
            Lua = {
              runtime = {
                version = "LuaJIT",
              },
              diagnostics = {
                globals = { "vim" },
              },
              workspace = {
                -- Make the server aware of Neovim runtime files
                library = vim.api.nvim_get_runtime_file("", true),
                checkThirdParty = false,
              },
              telemetry = {
                enable = false,
              },
            },
          },
        })

        vim.lsp.config("tailwindcss", {
          on_attach = on_attach,
          capabilities = capabilities,
          settings = {
            tailwindCSS = {
              classAttributes = { "class", "className", "classNames", "ngClass", "class:list" },
            },
          },
        })
      end,
    },
    {
      "ivanjermakov/troublesum.nvim",
      event = "DiagnosticChanged",
      config = true,
    },
    {
      "hrsh7th/nvim-cmp",
      dependencies = {
        "hrsh7th/cmp-buffer",
        "hrsh7th/cmp-cmdline",
        "hrsh7th/cmp-nvim-lsp",
        "hrsh7th/cmp-path",
        "onsails/lspkind.nvim",
        "kristijanhusak/vim-dadbod-completion",
        -- {
        --   "uga-rosa/cmp-dictionary",
        --   build =
        --   "mkdir -pv $HOME/.local/share/nvim/dict && aspell -d en dump master | aspell -l en expand > $HOME/.local/share/nvim/dict/en.dict",
        --   config = true,
        --   opts = {
        --     paths = { vim.fn.expand("$HOME/.local/share/nvim/dict/en.dict") },
        --   },
        -- },
        {
          "saadparwaiz1/cmp_luasnip",
          dependencies = {
            {
              "L3MON4D3/LuaSnip",
              build = "make install_jsregexp",
            },
          },
        },
        {
          "dcampos/cmp-emmet-vim",
          keys = {
            {
              "<c-y>",
              mode = "i",
              desc = "Emmet expansion in insert mode (you probably need to type `<c-y>,`)",
            },
          },
          dependencies = {
            {
              "mattn/emmet-vim",
              config = function()
                -- expand emmet snippet with <c-y>,
                vim.g.user_emmet_leader_key = "<C-y>"
              end,
            },
          },
        },
        {
          "roobert/tailwindcss-colorizer-cmp.nvim",
          config = true,
          opts = { color_square_width = 2 },
        },
      },
      config = function()
        local cmp = require("cmp")
        local luasnip = require("luasnip")
        local lspkind = require("lspkind")

        -- cmp-emmet-vim's get_file_type crashes when vim.treesitter.get_parser
        -- returns (true, nil) for buffers without a parser. Wrap complete in a
        -- pcall so the error doesn't bubble up through cmp's TextChangedI autocmd.
        do
          local ok, cmp_emmet = pcall(require, "cmp_emmet_vim")
          if ok then
            local original_complete = cmp_emmet.complete
            cmp_emmet.complete = function(self, request, callback)
              local complete_ok = pcall(original_complete, self, request, callback)
              if not complete_ok then
                callback()
              end
            end
          end
        end
        local s = luasnip.snippet
        local t = luasnip.text_node
        local i = luasnip.insert_node

        luasnip.add_snippets("markdown", {
          s("cc-feedback", {
            t({
              "---",
              "",
              "# Feedback",
              "",
              "",
            }),
            i(1),
          }),
          s("cc-assignment", {
            t({
              "# Study",
              "",
              "Read the following files:",
              "",
              "- ",
            }),
            i(1),
            t({
              "",
              "",
              "# Context",
              "",
              "# Tasks",
              "",
              "# Questions",
            }),
          }),
        })

        -- vim setting to make this all work
        vim.opt.completeopt = "menu,menuone,noselect"

        -- cmp setup
        cmp.setup({
          snippet = {
            expand = function(args)
              luasnip.lsp_expand(args.body)
            end,
          },
          style = {
            winhighlight = "NormalFloat:NormalFloat,FloatBorder:FloatBorder",
          },
          window = {
            completion = {
              border = { "╭", "─", "╮", "│", "╯", "─", "╰", "│" },
              scrollbar = "║",
              winhighlight = "Normal:Pmenu,FloatBorder:CmpCompletionBorder,CursorLine:PmenuSel,Search:None",
              autocomplete = {
                require("cmp.types").cmp.TriggerEvent.InsertEnter,
                require("cmp.types").cmp.TriggerEvent.TextChanged,
              },
            },
            documentation = {
              border = { "╭", "─", "╮", "│", "╯", "─", "╰", "│" },
              winhighlight = "NormalFloat:NormalFloat,FloatBorder:FloatBorder",
              scrollbar = "║",
            },
          },
          mapping = cmp.mapping.preset.insert({
            ["<C-n>"] = cmp.mapping(cmp.mapping.select_next_item(), { "i", "c" }),
            ["<C-p>"] = cmp.mapping(cmp.mapping.select_prev_item(), { "i", "c" }),
            ["<Tab>"] = cmp.mapping(function(fallback)
              if luasnip.expand_or_jumpable() then
                luasnip.expand_or_jump()
              else
                fallback()
              end
            end, { "i", "s" }),
            ["<S-Tab>"] = cmp.mapping(function(fallback)
              if luasnip.jumpable(-1) then
                luasnip.jump(-1)
              else
                fallback()
              end
            end, { "i", "s" }),
            ["<CR>"] = cmp.mapping.confirm({
              behavior = cmp.ConfirmBehavior.Replace,
              select = false,
            }),
          }),
          formatting = {
            format = lspkind.cmp_format({
              mode = "symbol",
              maxwidth = 50,
              ellipsis_char = "…",
              symbol_map = {
                Dictionary = "📗",
              },
            }),
          },
          sources = cmp.config.sources({
            {
              name = "nvim_lsp",
              -- group_index = 1,
              priority = 9,
            },
            {
              name = "vim-dadbod-completion",
              priority = 9,
              ft = { "sql", "mysql", "plsql" },
            },
            {
              name = "buffer",
              -- group_index = 3,
              priority = 7,
            },
            {
              name = "path",
              -- group_index = 6,
              priority = 2,
            },
            {
              name = "emmet_vim",
              group_index = 5,
              priority = 2,
              -- cmp-emmet-vim's get_file_type crashes when vim.treesitter.get_parser
              -- returns nil, so scope it to filetypes that have parsers and where
              -- emmet is actually useful.
              ft = {
                "html",
                "css",
                "scss",
                "less",
                "sass",
                "javascript",
                "javascriptreact",
                "typescript",
                "typescriptreact",
                "vue",
                "svelte",
                "astro",
                "markdown",
                "mdx",
              },
            },
            {
              name = "dictionary",
              keyword_length = 2,
              max_item_count = 3,
              group_index = 3,
              priority = 3,
            },
            {
              name = "luasnip",
              group_index = 4,
              priority = 4,
            },
          }),
        })

        -- Use buffer source for `/` and `?` (if you enabled `native_menu`, this won't work anymore).
        cmp.setup.cmdline({ "/", "?" }, {
          mapping = cmp.mapping.preset.cmdline(),
          sources = {
            { name = "buffer" },
          },
        })

        -- Use cmdline & path source for ':' (if you enabled `native_menu`, this won't work anymore).
        cmp.setup.cmdline(":", {
          mapping = cmp.mapping.preset.cmdline(),
          sources = cmp.config.sources({
            { name = "path", group_index = 1 },
            { name = "cmdline", group_index = 2 },
          }),
        })

        -- Preview tailwind colors in code completion
        cmp.config.formatting = {
          format = require("tailwindcss-colorizer-cmp").formatter,
        }

        -- Set up special configuration for SQL filetypes
        cmp.setup.filetype({ "sql", "mysql", "plsql" }, {
          sources = cmp.config.sources({
            { name = "vim-dadbod-completion" },
            { name = "buffer" },
            { name = "luasnip" },
          }),
        })

        require("dots.claude_skills").setup()
        cmp.setup.filetype("markdown", {
          sources = cmp.config.sources({
            { name = "claude_skills", priority = 10 },
            { name = "luasnip", priority = 4 },
            { name = "buffer", priority = 7 },
            { name = "path", priority = 2 },
            { name = "dictionary", keyword_length = 2, max_item_count = 3, priority = 3 },
          }),
        })
      end,
    },
    {
      "rachartier/tiny-inline-diagnostic.nvim",
      event = "VeryLazy", -- Or `LspAttach`
      priority = 1000, -- needs to be loaded in first
      config = function()
        require("tiny-inline-diagnostic").setup()
        vim.diagnostic.config({ virtual_text = false }) -- Only if needed in your configuration, if you already have native LSP diagnostics
      end,
    },
    -- }}}
    -- Commenting {{{
    {
      "JoosepAlviste/nvim-ts-context-commentstring",
      lazy = true,
      init = function()
        vim.g.skip_ts_context_commentstring_module = true
      end,
      config = function()
        require("ts_context_commentstring").setup({
          enable_autocmd = false,
        })
      end,
    },
    {
      "numToStr/Comment.nvim",
      keys = {
        { "gcc", mode = { "n", "v" }, desc = "Comment.nvim: Line-comment toggle" },
        { "gbc", mode = { "n", "v" }, desc = "Comment.nvim: Block-comment toggle keymap" },
        { "gc", mode = { "n", "v" }, desc = "Comment.nvim: Line-comment keymap" },
        { "gb", mode = { "n", "v" }, desc = "Comment.nvim: Block-comment keymap" },
        { "gcO", mode = { "n", "v" }, desc = "Comment.nvim: Add comment on the line above" },
        { "gco", mode = { "n", "v" }, desc = "Comment.nvim: Add comment on the line below" },
        { "gcA", mode = { "n", "v" }, desc = "Comment.nvim: Add comment at the end of line" },
      },
      config = true,
      opts = {
        ---LHS of toggle mappings in NORMAL mode
        toggler = {
          ---Line-comment toggle keymap
          line = "gcc",
          ---Block-comment toggle keymap
          block = "gbc",
        },
        ---LHS of operator-pending mappings in NORMAL and VISUAL mode
        opleader = {
          ---Line-comment keymap
          line = "gc",
          ---Block-comment keymap
          block = "gb",
        },
        ---LHS of extra mappings
        extra = {
          ---Add comment on the line above
          above = "gcO",
          ---Add comment on the line below
          below = "gco",
          ---Add comment at the end of line
          eol = "gcA",
        },
        ---Enable keybindings
        ---NOTE: If given `false` then the plugin won't create any mappings
        mappings = {
          ---Operator-pending mapping; `gcc` `gbc` `gc[count]{motion}` `gb[count]{motion}`
          basic = true,
          ---Extra mapping; `gco`, `gcO`, `gcA`
          extra = true,
        },
        -- ts_context_commentstring determines correct comment style in
        -- tsx/jsx where JS and JSX regions need different comments.
        -- Falls back to vim.bo.commentstring for filetypes without treesitter
        -- (e.g. env) to work around a Comment.nvim bug where get_parser
        -- returns nil without erroring, causing ft.contains(nil) to crash.
        pre_hook = function(ctx)
          local cs = require("ts_context_commentstring.integrations.comment_nvim").create_pre_hook()(ctx)
          return cs or vim.bo.commentstring
        end,
      },
    },
    -- }}}
    -- Vim God Tim Pope {{{
    {
      "kristijanhusak/vim-dadbod-ui",
      dependencies = {
        {
          "tpope/vim-dadbod",
          lazy = true,
          ft = "sql",
          cmd = "DB",
          config = function()
            vim.api.nvim_create_autocmd("FileType", {
              pattern = "sql",
              callback = function()
                vim.keymap.set("n", "<Leader>e", ":%DB g:auto<CR>", { buffer = true })
                vim.keymap.set("v", "<Leader>e", ":'<,'>DB g:auto<CR>", { buffer = true })
              end,
              desc = "<Leader>e will execute the current sql with vim-dadbod against DB g:auto",
            })
          end,
        },
        {
          "kristijanhusak/vim-dadbod-completion",
          ft = { "sql", "mysql", "plsql" },
          lazy = true,
          config = function()
            vim.api.nvim_create_autocmd("FileType", {
              pattern = { "sql", "mysql", "plsql" },
              callback = function()
                require("cmp").setup.buffer({ sources = { { name = "vim-dadbod-completion" } } })
              end,
              desc = "Enable vim-dadbod-completion in SQL buffers",
            })
          end,
        },
      },
      cmd = {
        "DBUI",
        "DBUIToggle",
        "DBUIAddConnection",
        "DBUIFindBuffer",
      },
      init = function()
        -- Your DBUI configuration
        vim.g.db_ui_use_nerd_fonts = 1
      end,
    },
    "tpope/vim-dispatch",
    "tpope/vim-dotenv",
    {
      "tpope/vim-eunuch",
      cmd = {
        "Rename",
        "Remove",
        "Delete",
        "Move",
        "Chmod",
        "Mkdir",
        "Cfind",
        "Clocate",
        "Lfind",
        "Llocate",
        "SudoWrite",
        "SudoEdit",
      },
    },
    {
      "tpope/vim-fugitive",
      cmd = "Git",
      keys = {
        { "<leader>gs", "<cmd>Git<CR>", mode = "n", desc = "Git status" },
        { "<leader>gb", "<cmd>Git blame<CR>", mode = "n", desc = "Git blame" },
        { "<leader>gp", "<cmd>Git pushy<CR>", mode = "n", desc = "Git pushy" },
      },
      init = function()
        vim.api.nvim_create_autocmd("FileType", {
          pattern = "gitcommit",
          callback = function()
            vim.keymap.set("n", "<Leader>s", ":wq<CR>", { buffer = true })
          end,
          desc = "My normal save shortcut will write the commit",
        })
      end,
    },
    {
      "tpope/vim-surround",
      dependencies = {
        "tpope/vim-repeat",
      },
      keys = {
        { "cs", desc = "vim-surround: change surrouding delimiter" },
        { "ds", desc = "vim-surround: delete surrouding delimiter" },
        { "ys", desc = "vim-surround: add surrouding delimiter" },
        { "S", desc = "vim-surround: add delimiter to selection", mode = "v" },
      },
    },
    {
      "tpope/vim-tbone",
      cmd = { "Tmux", "Twrite", "Tattach", "Tynak", "Tput" },
      keys = {
        { "<leader>ty", "<cmd>Tyank<CR>", mode = "n", desc = "tbone: Yank line into tmux buffer" },
        {
          "<leader>ty",
          "<cmd>'<,'>Tyank<CR>",
          mode = "v",
          desc = "tbone: Yank selection into tmux buffer",
        },
        { "<leader>tp", "<cmd>Tput<CR>", mode = { "n", "v" }, desc = "tbone: Paste text from tmux buffer" },
      },
    },
    -- }}}
    -- Github {{{
    {
      "Rawnly/gist.nvim",
      cmd = { "GistCreate", "GistCreateFromFile", "GistsList" },
      config = true,
      dependencies = {
        {
          "samjwill/nvim-unception",
          lazy = false,
          init = function()
            vim.g.unception_block_while_host_edits = true
          end,
        },
      },
    },
    {
      "tyru/open-browser.vim",
      cmd = { "OpenBrowser", "OpenBrowserSearch" },
      keys = {
        {
          "<leader>os",
          "<Plug>(openbrowser-search)",
          mode = { "n", "v" },
          desc = "open-browser-github.vim: search text in web browser",
        },
        {
          "gx",
          "<Plug>(openbrowser-open)",
          mode = { "n", "v" },
          desc = "open-browser-github.vim: search text in web browser",
        },
      },
    },
    {
      "tyru/open-browser-github.vim",
      dependencies = { "tyru/open-browser.vim" },
      cmd = { "OpenGithubFile", "OpenGithubIssue", "OpenGithubPullReq", "OpenGithubProject" },
      keys = {
        {
          "<D-S-,>",
          function()
            local root = vim.fn.systemlist("git rev-parse --show-toplevel")[1]
            local sha = vim.fn.systemlist("git rev-parse HEAD")[1]
            local remote = vim.fn.systemlist("git remote get-url origin")[1]
            if not root or not sha or not remote then
              vim.notify("Not in a git repo", vim.log.levels.ERROR)
              return
            end

            -- Parse remote URL to owner/repo
            local owner_repo = remote:match("github%.com[:/](.+)$")
            if not owner_repo then
              vim.notify("Remote is not a GitHub URL", vim.log.levels.ERROR)
              return
            end
            owner_repo = owner_repo:gsub("%.git$", "")

            -- File path relative to repo root
            local file = vim.fn.expand("%:p"):sub(#root + 2)

            -- Line range
            local mode = vim.fn.mode()
            local line_fragment
            if mode == "v" or mode == "V" or mode == "\22" then
              local start_line = vim.fn.line("v")
              local end_line = vim.fn.line(".")
              if start_line > end_line then
                start_line, end_line = end_line, start_line
              end
              if start_line == end_line then
                line_fragment = "#L" .. start_line
              else
                line_fragment = "#L" .. start_line .. "-L" .. end_line
              end
            else
              line_fragment = "#L" .. vim.fn.line(".")
            end

            local url = "https://github.com/" .. owner_repo .. "/blob/" .. sha .. "/" .. file .. line_fragment
            vim.fn.setreg("+", url)
            vim.notify("Copied: " .. url)
          end,
          mode = { "n", "v" },
          desc = "Copy GitHub permalink to clipboard",
        },
      },
    },
    -- }}}
    -- HTTP Client {{{
    {
      "rest-nvim/rest.nvim",
      dependencies = { "nvim-lua/plenary.nvim" },
      tag = "v3.11.1",
      ft = "http",
      config = function()
        require("rest-nvim").setup({
          ui = {
            winbar = true,
            ---@class rest.Config.UI.Keybinds
            keybinds = {
              ---@type string Mapping for cycle to previous result pane
              prev = "H",
              ---@type string Mapping for cycle to next result pane
              next = "L",
            },
          },
          clients = {
            curl = {
              statistics = {},
            },
          },
        })

        vim.api.nvim_create_autocmd("FileType", {
          pattern = "http",
          callback = function()
            vim.keymap.set("n", "<Leader>e", ":hor Rest run<CR>", { buffer = true })
          end,
          desc = "<Leader>e will execute the current file with rest.nvim",
        })

        vim.api.nvim_create_autocmd("FileType", {
          pattern = "json",
          callback = function()
            vim.opt_local.formatprg = "jq ."
          end,
          desc = "Use jq for JSON formatting (used by rest.nvim response pretty printing)",
        })
      end,
    },
    -- }}}
    -- Syntax Highlighting {{{
    {
      -- Maintained fork; norcalli's original calls the deprecated vim.tbl_flatten
      "catgoose/nvim-colorizer.lua",
      ft = {
        "css",
        "less",
        "scss",
        "sass",
        "html",
        "javascript",
        "javascriptreact",
        "typescript",
        "typescriptreact",
      },
      config = function(self)
        require("colorizer").setup({
          filetypes = self.ft,
          user_default_options = {
            css = true,
            css_fn = true,
          },
        })
      end,
    },
    { "fourjay/vim-password-store", ft = "pass" },
    {
      "davidmh/mdx.nvim",
      config = true,
      dependencies = { "nvim-treesitter/nvim-treesitter" },
      event = { "BufEnter *.mdx" },
    },
    {
      -- Make sure to set this up properly if you have lazy=true
      "MeanderingProgrammer/render-markdown.nvim",
      opts = {
        file_types = { "markdown", "Avante" },
        heading = {
          backgrounds = {
            "Function",
            "Function",
            "Function",
            "Function",
            "Function",
            "Function",
          },
        },
      },
      ft = { "markdown", "Avante" },
    },
    -- }}}
  },
  -- }}}
  {
    -- rest.nvim needs luarocks. Homebrew no longer ships lua@5.1, so let
    -- lazy.nvim build its own Lua 5.1 + luarocks via hererocks.
    rocks = { hererocks = true },
  }
)
-- }}}

-- File handling {{{
-- Gotta have these
vim.cmd("filetype plugin indent on")
vim.cmd("syntax enable")

-- Set default line endings as Unix
vim.g.fileformat = "unix"
vim.opt.fileformats = "unix,dos,mac"

-- 😍 ❤️ UTF-8
vim.g.encoding = "utf-8"
vim.g.fileencoding = "utf-8"
vim.g.bomb = false

-- Read files if they change outside of Vim
vim.opt.autoread = true

-- Indenting
-- Most of these should be overridden by Editorconfig
vim.opt.tabstop = 2 -- I like my tabs to seem like two spaces
vim.opt.shiftwidth = 2 -- I'd also like to shift lines the same amount of spaces
vim.opt.softtabstop = 2 -- If using expandtab for some reason, use two spaces
vim.opt.autoindent = true -- Copy indenting from original block of text when yanked/pulled
vim.opt.expandtab = true -- Hard tabs are fun in theory, but don't work with other people
vim.opt.smarttab = true -- Make expandtab more tolerable
vim.opt.shiftround = true -- Round indents to multiples of shiftwidth
vim.opt.copyindent = true
vim.opt.smartindent = false -- Disabling this because it messes up pasting with indents

-- nvim history
vim.opt.history = 10000

-- I hate backups. There's no point anymore!
vim.opt.backup = false
vim.opt.writebackup = false

-- Swap files
vim.opt.swapfile = true
local swap_dir = vim.fn.expand("~/.local/state/nvim/swap")
if vim.fn.isdirectory(swap_dir) == 0 then
  vim.fn.mkdir(swap_dir, "p")
end
vim.opt.directory = swap_dir .. "//"

-- Persistent undo is pretty awesome. It basically builds all sorts
-- of version control straight into your editor. It commits when ever
-- you leave insert/replace/change/etc. to normal. Gundo allows you to
-- see all of your edits in diff style so you can revert back to certain
-- parts in time.
vim.opt.undofile = true
vim.opt.undolevels = 10000
-- }}}

-- Behavior {{{
-- Set the title properly
vim.opt.title = true

-- Fancy (quick) search highlighting
vim.opt.hlsearch = true
vim.opt.incsearch = true

-- CMD mode
-- When I search, I don't need to capitalize…
vim.opt.ignorecase = true
vim.opt.infercase = true
vim.opt.smartcase = true -- …but when I do, it'll pair down the search.
vim.opt.magic = true -- Do You Believe In (Perl) Magic?
vim.opt.gdefault = true -- Use global by default when replacing

if vim.fn.exists("shellslash") == 1 then
  vim.opt.shellslash = true -- When in Windows, you can use / instead of \
end

-- I have these wildignores commented out because they prevent NERDTree from
-- showing these files and will break Fugitive. Uncomment these if you want to
-- make Vim's autocomplete more relevant.
vim.cmd([[
  " set wildignore+=.git,.svn,.hg " Version control files
  " set wildignore+=*.jpg,*.jpeg,*.png,*.psd,*.ai,*.bmp,*.gif " Images
  set wildignore+=*.psd,*.ai " Images
  set wildignore+=*.o,*.obj,*.bak,*.exe
  set wildignore+=*.mp4,*.ogg,*.m4v,*.ogv,*.mp3 " Mulitmedia files
  set wildignore+=*.pyc,*.pyo,*.egg-info,.ropeproject,.tox " Python bullshit
  set wildignore+=.DS_Store " OSX bullshit
  set wildignore+=*.hist
]])

-- Stay in the same column when jumping around
vim.opt.startofline = false

-- Backspace all the things!
vim.opt.backspace = "indent,eol,start"

-- Don't use more than one space after punctuation
vim.opt.joinspaces = false

-- Folding
vim.opt.foldenable = false
vim.opt.foldmethod = "manual"

-- I don't need Vim telling me where I can't go!
vim.opt.virtualedit = "all"

-- Enable the mouse in the default modes
-- I'm done being an anti-mouse zealot
vim.opt.mouse = "nvi"

-- Hide mouse when typing
vim.opt.mousehide = true

-- Make searching blazing fast
if vim.fn.executable("rg") then
  vim.opt.grepprg = "rg --color=never"
  vim.opt.grepformat = "%f:%l:%c:%m"
  vim.g.ackprg = "rg --vimgrep"
elseif vim.fn.executable("ag") then
  vim.opt.grepprg = "ag --vimgrep $*"
  vim.opt.grepformat = "%f:%l:%c:%m"
  vim.g.ackprg = "ag --vimgrep"
end
-- }}}

-- autocmds {{{
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = "*",
  command = ":%s/\\s\\+$//e",
  desc = "Remove trailing whitespace when saving files",
})

vim.api.nvim_create_autocmd("InsertLeave", {
  pattern = "*",
  command = "set nopaste paste?",
  desc = "Exit paste mode upon leaving insert",
})

vim.api.nvim_create_autocmd("VimResized", {
  pattern = "*",
  callback = function()
    vim.cmd(t("normal! <C-w>="))
  end,
  desc = "Resize splits as vim is resized",
})

local crosshairAugroup = vim.api.nvim_create_augroup("BufferCrosshair", {})
vim.api.nvim_create_autocmd("WinLeave", {
  pattern = "*",
  group = crosshairAugroup,
  callback = function()
    vim.opt.cursorline = false
    vim.opt.colorcolumn = ""
  end,
  desc = "Window crosshair: Remove cursorline and colorcolumn when buffer loses focus",
})

vim.api.nvim_create_autocmd({ "WinEnter", "BufEnter", "BufNewFile" }, {
  pattern = "*",
  group = crosshairAugroup,
  callback = function()
    vim.opt.cursorline = true
    vim.opt.colorcolumn = "+1"
  end,
  desc = "Window crosshair: Restore cursorline and colorcolumn when buffer gains focus",
})
-- }}}

-- Theme {{{
-- I Think It's Beautiful That Your Are 256 Colors Too
-- https://www.youtube.com/watch?v=bZ6b5ghZZN0
vim.cmd("set t_Co=256") -- 256 color support in terminal
vim.opt.termguicolors = true
-- 'background' is set in set_colorscheme(), which runs before this

-- Don't make my terminal less transparent
-- NormalNC targets unfocused splits
vim.api.nvim_set_hl(0, "Normal", { bg = "NONE", ctermbg = "NONE" })
vim.api.nvim_set_hl(0, "NormalNC", { bg = "NONE", ctermbg = "NONE" })

vim.api.nvim_create_autocmd("ColorScheme", {
  pattern = "*",
  callback = function()
    vim.api.nvim_set_hl(0, "Normal", { bg = "NONE", ctermbg = "NONE" })
    vim.api.nvim_set_hl(0, "NormalNC", { bg = "NONE", ctermbg = "NONE" })

    if vim.g.colors_name and is_light_theme(vim.g.colors_name) then
      apply_light_theme_fixes()
    end
  end,
  desc = "Maintain terminal transparency and fix light theme highlights",
})

-- Make most comments italic
update_hl("Comment", { italic = true })

-- Override some treesitter/default styles
-- Use `:Inspect` to see the group under the cursor is
update_hl("TSVariable", { link = "TSText" })
update_hl("TSTypeBuiltin", { link = "TSType" })
update_hl("TSVariableBuiltin", { italic = false })
update_hl("TSFuncBuiltin", { italic = false })
update_hl("TSTitle", { bg = "NONE", ctermbg = "NONE" })
update_hl("PreProc", { italic = false })
update_hl("@comment.gitcommit", { italic = false })
update_hl("@property.tsx", { link = "TSLabel" })
-- }}}

-- Look & Feel {{{
-- Word Wrap
vim.opt.wrap = false -- I like scrolling off the screen
vim.opt.textwidth = 80 -- Standard width for terminals
vim.opt.formatoptions = "oqn1tc" -- Check out 'fo-table' to see what this does.

-- Status bar
vim.opt.ruler = true
vim.opt.showcmd = true
vim.opt.laststatus = 2
vim.opt.cmdheight = 2
vim.opt.showmode = false -- Powerline shows mode now

-- Completely hide concealed text (i.e. snippets)
-- vim.opt.conceallevel = 2
-- vim.opt.concealcursor = 'i'

-- When vertically scrolling, pad cursor 5 lines
vim.opt.scrolloff = 5
vim.opt.sidescrolloff = 5

-- List characters
vim.opt.list = false
vim.opt.listchars = "tab:▸∙,eol:␤,trail:∘"
vim.keymap.set("n", "<Leader>ll", ":setlocal list!<CR>", {
  desc = "Toggle list chars",
})

-- Timeout settings
vim.opt.timeout = true
vim.opt.ttimeout = false
vim.opt.timeoutlen = 1000

-- Split handling
vim.opt.splitbelow = true
vim.opt.splitright = true

-- Editors should be seen and not heard
vim.opt.errorbells = false
vim.opt.visualbell = false
-- set t_vb=

-- Line Numbers
-- Use hybrid lines by setting both
vim.opt.numberwidth = 2

-- Default cursor to block, but change to bar in insert mode
vim.opt.guicursor = "n-v-c:block,i-ci-ve:ver25,r-cr:hor20,o:hor50"

local _numberingMode = 0
local function numberingCycle(silent)
  if _numberingMode == 0 then
    vim.opt.number = true
    vim.opt.relativenumber = true
    _numberingMode = _numberingMode + 1
    if not silent then
      print("Hybrid number line!")
    end
    return
  elseif _numberingMode == 1 then
    vim.opt.number = true
    vim.opt.relativenumber = false
    _numberingMode = _numberingMode + 1
    if not silent then
      print("Normal number line!")
    end
    return
  else
    vim.opt.number = false
    vim.opt.relativenumber = false
    _numberingMode = 0
    if not silent then
      print("No number line!")
    end
    return
  end
end

numberingCycle(true)

vim.keymap.set("n", "<Leader>rn", numberingCycle, {
  desc = "Cycle through relative and number, just number, no numbers",
})
--}}}

-- Keyboard shortcuts {{{
-- Window Navigation
vim.keymap.set("n", "<C-h>", ":wincmd h<CR>", {
  desc = "Navigate to window left",
  silent = true,
})
vim.keymap.set("n", "<C-j>", ":wincmd j<CR>", {
  desc = "Navigate to window below",
  silent = true,
})
vim.keymap.set("n", "<C-k>", ":wincmd k<CR>", {
  desc = "Navigate to window above",
  silent = true,
})
vim.keymap.set("n", "<C-l>", ":wincmd l<CR>", {
  desc = "Navigate to window right",
  silent = true,
})

-- Window Resizing
vim.keymap.set("n", "<C-Up>", ":resize +1<CR>")
vim.keymap.set("n", "<C-Down>", ":resize -1<CR>")
vim.keymap.set("n", "<C-Left>", ":vertical resize -1<CR>")
vim.keymap.set("n", "<C-Right>", ":vertical resize +1<CR>")
vim.keymap.set("n", "<Leader>ee", ":wincmd =<CR>")

-- Alternate increment mappings for screen and tmux
vim.keymap.set("n", "+", "<C-a>", {
  desc = "Increment number under cursor",
})
vim.keymap.set("n", "-", "<C-x>", {
  desc = "Decrement number under cursor",
})

-- Easier line jumping
vim.keymap.set({ "n", "v" }, "H", "^", {
  desc = "Move to beginning of line",
})
vim.keymap.set({ "n", "v" }, "L", "$", {
  desc = "Move to end of line",
})

vim.keymap.set("n", "<Leader><Leader>", ":nohlsearch<CR>", {
  desc = "Toggle search highlighting",
})

vim.keymap.set("n", "<Leader>ve", function()
  if vim.opt.virtualedit == "all" then
    vim.opt.virtualedit = "onemore"
  else
    vim.opt.virtualedit = "all"
  end
end, { desc = "Toggle virtual editing" })

-- Toggle arrow keys
local _arrowKeysEnabled = true

local function toggleArrowKeys(silent)
  _arrowKeysEnabled = not _arrowKeysEnabled
  vim.keymap.set("n", "<Up>", _arrowKeysEnabled and "k" or ":resize +5<cr>")
  vim.keymap.set("n", "<Down>", _arrowKeysEnabled and "j" or ":resize -5<cr>")
  vim.keymap.set("n", "<Left>", _arrowKeysEnabled and "h" or ":vertical resize +5<cr>")
  vim.keymap.set("n", "<Right>", _arrowKeysEnabled and "l" or ":vertical resize -5<cr>")
  vim.keymap.set("i", "<Up>", _arrowKeysEnabled and "<Up>" or "<Nop>")
  vim.keymap.set("i", "<Down>", _arrowKeysEnabled and "<Down>" or "<Nop>")
  vim.keymap.set("i", "<Left>", _arrowKeysEnabled and "<Left>" or "<Nop>")
  vim.keymap.set("i", "<Right>", _arrowKeysEnabled and "<Right>" or "<Nop>")

  if not silent then
    print(_arrowKeysEnabled and "Arrow Keys Enabled" or "Arrow Keys Disabled")
  end
end

toggleArrowKeys(true)

vim.keymap.set("n", "<Leader>ak", toggleArrowKeys, {
  desc = "Toggle arrow keys for weaklings trying to use my vim",
})

-- Map <Esc> to my right hand
vim.keymap.set("i", "jj", "<Esc>")
vim.keymap.set("i", "JJ", "<Esc>")

-- Easy paste toggling
vim.keymap.set("n", "<Leader>pt", ":set paste! paste?<CR>")

-- Yank should work just like every other Vim verb
vim.keymap.set("n", "Y", "y$", {
  desc = "Yank to end of line",
})

-- D yanks to end of line like every other Vim verb
vim.keymap.set("n", "D", "d$", {
  desc = "Delete to end of line",
})

-- Undo/redo now make sense
vim.keymap.set("n", "U", ":redo<CR>")

-- Don't unindent with hash symbol
vim.keymap.set("n", "#", "#")

-- Yank lines to system clipboard in visual
vim.keymap.set("v", "<Leader>Y", '"+y', {
  desc = "Yank lines to system clipboard",
})

-- Jump between bracket pairs easily
-- Not using remap so I can use matchit
vim.keymap.set({ "n", "v" }, "<Tab>", "%", {
  remap = true,
  desc = "Jump between matching pairs",
})

-- Faster and more satisfying command mode access
vim.keymap.set({ "n", "v" }, "<Space>", ":", {
  desc = "Smack the space bar as hard as you can to enter command mode",
})

-- Toggle local line wrapping
vim.keymap.set("n", "<Leader>wp", ":setlocal wrap!<CR>", {
  desc = "Toggle line wrapping",
})

-- Saving & Quiting Shortcuts
vim.keymap.set("n", "<Leader>s", ":write<CR>")
vim.keymap.set("n", "<Leader>qa", ":qall<CR>")
vim.keymap.set("n", "<Leader>qq", ":quit<CR>")
vim.keymap.set("n", "<Leader>tt", ":tabnew<CR>")
vim.keymap.set("n", "<Leader>tc", ":tabclose<CR>")

-- Sane movement
vim.keymap.set("n", "j", "gj")
vim.keymap.set("n", "k", "gk")
vim.keymap.set("n", "gj", "j")
vim.keymap.set("n", "gk", "k")

-- Shift blocks visually in visual mode and retain the selection
vim.keymap.set("v", "<", "<gv", {
  desc = "Shift block left while retaining selection",
})
vim.keymap.set("v", ">", ">gv", {
  desc = "Shift block right while retaining selection",
})

-- Insert horizontal ellipsis in insert mode
vim.keymap.set("i", "\\...", "…")

-- Insert plus-minus in insert mode
vim.keymap.set("i", "\\+-", "±")

-- Toggle local spelling
vim.keymap.set("n", "<Leader>pl", "setlocal spell!")

-- Open the quickfix window for the buffer
vim.keymap.set("n", "<Leader>fl", vim.diagnostic.setqflist, {
  desc = "Open the quickfix list for the buffer",
})

vim.keymap.set("n", "<Leader>pwd", function()
  local rel_path = git_relative_path(vim.fn.expand("%:p"))
  vim.fn.setreg("+", rel_path)
  print(rel_path .. " (copied to clipboard)")
end, { desc = "Print relative path to current file and copy to clipboard" })

-- My ideal state of using vim is to have it always in autochdir. This means,
-- whenever I open a new a file in a different directory, all vim commands for
-- file operations become scoped to that directory. As I navigate splits, it
-- will continuously change directories at the speed I move.
--
-- Unfortunately, almost no vim plugins work just right with that setup. ctrl-p
-- will always be relative to the root of the git repo, which feels right.
-- Grepper and telescope will be relative to the local file, which feels wrong.
-- nerdtree will be relative to the focused file upon opening, but nvim-tree is
-- gonna do whatever it likes. There is literally no way to win here.
--
-- Rather then fight these tools, I've switched up how autochdir can work for
-- me.
--
-- <Leader>acd will toggle autochdir on and off, restoring the directory vim was
-- opened with when it's off and setting it to the current file's directory when
-- it turns on (just for that buffer tho, might want to get frisky and mess with
-- some neighboring files in another split as I go)
--
-- <Leader>cd will set the working directory to the directory of the focused
-- buffer for all of vim. This can be useful when I want vim's plugins to start
-- operating relatively.
--
-- https://vimways.org/2019/vim-and-the-working-directory/
local _workingDirectoryVimWasOpenedFrom = vim.fn.getcwd()
local _acd = false
vim.opt.autochdir = _acd

vim.keymap.set("n", "<Leader>acd", function()
  _acd = not _acd

  if _acd then
    vim.opt.autochdir = _acd
    local _targetPath = vim.fs.dirname(vim.api.nvim_buf_get_name(0))
    vim.api.nvim_set_current_dir(_targetPath)
    print(string.format("turned on autochdir and set cwd to %s", _targetPath))
  else
    vim.opt.autochdir = _acd
    vim.api.nvim_set_current_dir(_workingDirectoryVimWasOpenedFrom)
    print(string.format("turned off autochdir and set cwd to %s", _workingDirectoryVimWasOpenedFrom))
  end
end, { desc = "Toggle autochdir automagically" })

vim.keymap.set("n", "<Leader>cd", function()
  local _targetPath = vim.fs.dirname(vim.api.nvim_buf_get_name(0))
  _workingDirectoryVimWasOpenedFrom = _targetPath
  vim.cmd(string.format("cd! %s", _targetPath))
  print(string.format("set cwd to %s", _targetPath))
end, { desc = "Set working directory to the directory of the focused buffer" })

-- Insert a long-ish paragraph of hipster ipsum
vim.keymap.set("n", "<Leader>hi", function()
  local ipsum = vim.fn.system('curl -s "https://hipsum.co/api/?type=hipster-centric&sentences=5" | jq -r ".[]"')
  vim.fn.execute(string.format("normal! i%s", ipsum))
  vim.fn.execute("normal! kgqqj")
end, { desc = "Insert a paragraph of hipster ipsum" })

-- Dictionary lookup using dict.org (requires ~/.dictrc with "server dict.org")
vim.keymap.set("n", "<Leader>d", function()
  local word = vim.fn.expand("<cword>")
  if word == "" then
    return
  end

  local output = vim.fn.system("dict '" .. word .. "' 2>&1")
  local lines = vim.split(output, "\n")

  -- Create buffer and window
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.api.nvim_set_option_value("buftype", "nofile", { buf = buf })
  vim.api.nvim_set_option_value("bufhidden", "wipe", { buf = buf })
  vim.api.nvim_set_option_value("filetype", "markdown", { buf = buf })

  local width = math.min(80, vim.o.columns - 4)
  local height = math.min(#lines, vim.o.lines - 4)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    col = math.floor((vim.o.columns - width) / 2),
    row = math.floor((vim.o.lines - height) / 2),
    style = "minimal",
    border = "rounded",
    title = " " .. word .. " ",
    title_pos = "center",
  })

  vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = buf, silent = true })
  vim.keymap.set("n", "<Esc>", "<cmd>close<CR>", { buffer = buf, silent = true })
end, { desc = "Look up word under cursor in dictionary (dict.org)" })
-- }}}

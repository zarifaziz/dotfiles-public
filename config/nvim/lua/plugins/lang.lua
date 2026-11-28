return {
  -- Golang
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        gopls = {
          settings = {
            gopls = {
              gofumpt = true,
              codelenses = {
                gc_details = false,
                generate = true,
                regenerate_cgo = true,
                run_govulncheck = true,
                test = true,
                tidy = true,
                upgrade_dependency = true,
                vendor = true,
              },
              hints = {
                assignVariableTypes = true,
                compositeLiteralFields = true,
                compositeLiteralTypes = false,
                constantValues = false,
                functionTypeParameters = true,
                parameterNames = true,
                rangeVariableTypes = true,
              },
              analyses = {
                fieldalignment = false,
                nilness = true,
                unusedparams = true,
                unusedwrite = true,
                useany = true,
              },
              completeUnimported = true,
              staticcheck = true,
              directoryFilters = { "-.git", "-.vscode", "-.idea", "-.vscode-test", "-node_modules" },
              semanticTokens = true,
              usePlaceholders = false,
            },
          },
        },
      },
    },
  },
  {
    "fang2hou/go-impl.nvim",
    ft = "go",
    dependencies = {
      "MunifTanjim/nui.nvim",
      "nvim-lua/plenary.nvim",

      -- Choose one of the following fuzzy finder
      "folke/snacks.nvim",
    },
    opts = {
      receiver = {
        predict_abbreviation = function(struct_name)
          if not struct_name then
            return ""
          end
          local abbreviation = string.sub(struct_name, 1, 1)
          return string.lower(abbreviation) .. " *" .. struct_name
        end,
      },
    },
    keys = {
      {
        "<localleader>gi",
        function()
          require("go-impl").open()
        end,
        mode = { "n" },
        desc = "Go Impl",
      },
    },
  },
  -- {
  --   "mfussenegger/nvim-lint",
  --   init = function()
  --     require("lint").linters.golangcilint.args = {
  --       "--module-download-mode=vendor",
  --     }
  --   end,
  --   opts = {
  --     linters_by_ft = {
  --       go = { "golangcilint" },
  --     },
  --   },
  -- },

  -- Markdown
  -- Disabled markview.nvim - conflicts with LazyVim markdown extras
  -- {
  --   "OXY2DEV/markview.nvim",
  --   lazy = false,
  --   dependencies = { "saghen/blink.cmp" },
  --   ---@class mkv.config
  --   config = function()
  --     local presets = require("markview.presets")
  --     require("markview").setup({
  --       experimental = { check_rtp = false },
  --       preview = {
  --         filetypes = {
  --           "md",
  --           "markdown",
  --           "norg",
  --           "rmd",
  --           "org",
  --           "vimwiki",
  --           "typst",
  --           "latex",
  --           "quarto",
  --           "Avante",
  --           "codecompanion",
  --         },
  --         ignore_buftypes = {},
  --         modes = { "n", "no", "c", "i" },
  --         debounce = 0,
  --         condition = function(buffer)
  --           local ft, bt = vim.bo[buffer].ft, vim.bo[buffer].bt
  --           if bt == "nofile" and ft == "codecompanion" then
  --             return true
  --           elseif bt == "nofile" then
  --             return false
  --           else
  --             return true
  --           end
  --         end,
  --       },
  --       markdown = {
  --         headings = presets.headings.marker,
  --       },
  --     })
  --   end,
  -- },
  {
    "iamcco/markdown-preview.nvim",
    init = function()
      vim.g.mkdp_theme = "light"
      vim.g.mkdp_auto_close = 0
      vim.g.mkdp_combine_preview = 1
      vim.g.mkdp_combine_preview_auto_refresh = 1
      vim.g.mkdp_markdown_css = vim.fn.expand("~/.config/nvim/markdown-preview.css")
    end,
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    enabled = false,
    opts = {
      render_modes = true,
      heading = {
        sign = false,
        icons = {},
      },
    },
    ft = { "markdown", "codecompanion", "Avante" },
  },
  {
    "mfussenegger/nvim-lint",
    init = function()
      require("lint").linters["markdownlint-cli2"].args = {
        "--config",
        "~/.markdownlint-cli2.jsonc",
      }
    end,
    opts = {
      linters_by_ft = {
        markdown = { "markdownlint-cli2" },
      },
    },
  },

  -- Scala
  {
    "scalameta/nvim-metals",
    ft = {
      "scala",
      "java",
      "sbt",
    },
    opts = function()
      local opts = require("metals").bare_config()
      opts.settings = {
        showImplicitArguments = true,
        excludedPackages = { "akka.actor.typed.javadsl", "com.github.swagger.akka.javadsl" },
      }
      return opts
    end,
    config = function(_, opts)
      local dap = require("dap")
      dap.configurations.scala = {
        {
          type = "scala",
          request = "launch",
          name = "Run Or Test",
          metals = {
            runType = "runOrTestFile",
          },
        },
        {
          type = "scala",
          request = "launch",
          name = "Test Target",
          metals = {
            runType = "testTarget",
          },
        },
      }
      opts.on_attach = require("lazyvim.util").lsp.on_attach(function()
        require("metals").setup_dap()
      end)
      require("metals").initialize_or_attach(opts)
    end,
  },

  -- YAML
  {
    "neovim/nvim-lspconfig",
    opts = {
      -- make sure mason installs the server
      servers = {
        yamlls = {
          capabilities = {
            textDocument = {
              foldingRange = {
                dynamicRegistration = false,
                lineFoldingOnly = true,
              },
            },
          },
          settings = {
            redhat = { telemetry = { enabled = false } },
            yaml = {
              keyOrdering = false,
              format = {
                enable = true,
              },
              validate = true,
              schemaStore = {
                -- Must disable built-in schemaStore support to use
                -- schemas from SchemaStore.nvim plugin
                enable = false,
                -- Avoid TypeError: Cannot read properties of undefined (reading 'length')
                url = "",
              },
              schemas = vim.tbl_deep_extend(
                "force",
                require("schemastore").yaml.schemas({
                  -- select subset from the JSON schema catalog
                  select = {
                    "kustomization.yaml",
                    "docker-compose.yml",
                    "GitHub Workflow",
                    "Helm Chart.yaml",
                    "Helm Chart.lock",
                  },
                }),
                {
                  ["https://raw.githubusercontent.com/fluxcd-community/flux2-schemas/refs/heads/main/helmrelease-helm-v2.json"] = "release.yaml",
                }
              ),
            },
          },
          on_new_config = function(new_config)
            new_config.settings.yaml.schemas = vim.tbl_deep_extend(
              "force",
              new_config.settings.yaml.schemas or {},
              require("schemastore").yaml.schemas()
            )
          end,
        },
      },
    },
  },
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, { "helm-ls" })
    end,
  },

  -- Polar
  {
    "osohq/polar.vim",
    ft = { "polar" },
  },

  -- Nix
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        nix = { "alejandra" },
      },
    },
  },

  -- PHP
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, { "phpactor" })
    end,
  },

  -- HTTP
  {
    "rest-nvim/rest.nvim",
    ft = { "http" },
    rocks = { enabled = false },
    keys = {
      {
        "<localleader>o",
        "<cmd>Rest open",
        desc = "Open result pane",
        mode = { "n" },
      },
      {
        "<localleader>r",
        "<cmd>Rest run",
        desc = "Run request under the cursor.",
        mode = { "n" },
      },
      {
        "<localleader>R",
        "<cmd>Rest run {name}",
        "Run request with name {name}",
        mode = { "n" },
      },
      {
        "<localleader>h",
        "<cmd>Rest last",
        desc = "Run last request",
        mode = { "n" },
      },
      {
        "<localleader>l",
        "<cmd>Rest logs",
        desc = "Edit logs file",
        mode = { "n" },
      },
      {
        "<localleader>c",
        "<cmd>Rest cookies",
        desc = "Edit cookies file",
        mode = { "n" },
      },
      {
        "<localleader>eo",
        "<cmd>Rest env show",
        desc = "Show dotenv file registered to current .http file",
        mode = { "n" },
      },
      {
        "<localleader>es",
        "<cmd>Rest env select ",
        desc = "Select & register .env file with vim.ui.select()",
        mode = { "n" },
      },
      { "<localleader>er", "<cmd>Rest env set ", desc = "Register .env file to current .http file", mode = { "n" } },
    },
  },

  -- Neotest
  {
    "nvim-neotest/neotest",
    dependencies = {
      "marilari88/neotest-vitest",
      "MisanthropicBit/neotest-busted",
      "fredrikaverpil/neotest-golang",
    },
    opts = {
      output = {
        enabled = true,
        open_on_run = "short",
      },
      output_panel = {
        enabled = true,
        open = "botright split | resize 15",
      },
      adapters = {
        ["neotest-vitest"] = {},
        ["neotest-golang"] = {
          -- runner = "gotestsum",
          warn_test_name_dupes = false,
          warn_test_not_executed = false,
        },
      },
    },
  },
  {
    "fredrikaverpil/neotest-golang",
  },

  -- TypeScript

  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        vtsls = {
          root_dir = function(fname)
            local node = vim.fs.root(fname, { "package.json", "node_modules" })
            if node then
              local deno = vim.fs.root(fname, { "deno.json" })
              if not deno or #deno > #node then
                return node
              end
            end
            return "."
          end,
        },
      },
    },
  },

  -- Alloy
  {
    "grafana/vim-alloy",
    ft = { "alloy" },
  },

  -- GraphQL
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        graphql = {},
      },
    },
  },

  -- CSV
  {
    "hat0uma/csvview.nvim",
    ft = "csv",
    ---@module "csvview"
    ---@type CsvView.Options
    opts = {
      parser = { comments = { "#", "//" } },
      keymaps = {
        -- Text objects for selecting fields
        textobject_field_inner = { "if", mode = { "o", "x" } },
        textobject_field_outer = { "af", mode = { "o", "x" } },
        -- Excel-like navigation:
        -- Use <Tab> and <S-Tab> to move horizontally between fields.
        -- Use <Enter> and <S-Enter> to move vertically between rows and place the cursor at the end of the field.
        -- Note: In terminals, you may need to enable CSI-u mode to use <S-Tab> and <S-Enter>.
        jump_next_field_end = { "<Tab>", mode = { "n", "v" } },
        jump_prev_field_end = { "<S-Tab>", mode = { "n", "v" } },
        jump_next_row = { "<Enter>", mode = { "n", "v" } },
        jump_prev_row = { "<S-Enter>", mode = { "n", "v" } },
      },
      view = {
        display_mode = "border",
        min_column_width = 3,
      },
    },
    cmd = { "CsvViewEnable", "CsvViewDisable", "CsvViewToggle" },
  },

  -- SQL
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = function(_, opts)
      opts.formatters.sqlfluff = {
        args = { "format", "--dialect=postgres", "-" },
      }
      return opts
    end,
  },


  -- Rust
  {
    "mrcjkb/rustaceanvim",
    keys = {
      {
        "<localleader>m",
        "<cmd>RustLsp expandMacro<cr>",
        desc = "Expand macro",
        ft = "rust",
      },
    },
  },

}

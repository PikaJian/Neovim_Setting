-- 從 Claude 終端機視窗往 h/j/k/l 方向移動：
--   * 浮動視窗：先收起來（之後按 ,ch 再叫回來），回到原本的編輯視窗後再繼續往該方向走
--   * 移動時有 vim-tmux-navigator 就用它（到邊界會跨到 tmux pane），沒有就用 wincmd
local function claude_nav(dir)
  local cmds = { h = "Left", j = "Down", k = "Up", l = "Right" }
  local function go()
    if vim.fn.exists(":TmuxNavigate" .. cmds[dir]) == 2 then
      vim.cmd("TmuxNavigate" .. cmds[dir])
    else
      vim.cmd("wincmd " .. dir)
    end
  end
  return function(self)
    vim.cmd("stopinsert")
    vim.schedule(function()
      if self and self.win and vim.api.nvim_win_is_valid(self.win)
          and vim.api.nvim_win_get_config(self.win).relative ~= "" then
        self:hide()
        vim.schedule(go)
      else
        go()
      end
    end)
  end
end

return
{
  -- copilot
  {
    "zbirenbaum/copilot.lua",
    cmd = "Copilot",
    build = ":Copilot auth",
    -- event = "VeryLazy",
    opts = {
          panel = {
            enabled = false,
          },
          suggestion = {
            enabled = false,
          },
          filetypes = {
            yaml = false,
            markdown = false,
            help = false,
            gitcommit = false,
            gitrebase = false,
            hgcommit = false,
            svn = false,
            cvs = false,
            ["."] = false,
          },
          copilot_node_command = 'node', -- Node.js version must be > 18.x
          server_opts_overrides = {},
    },
    config = function(opts)
      print("copilot.lua setup")
      if vim.g.copilot == 1 then
        require('copilot').setup(opts)
      end
    end,

  },
  {
  "olimorris/codecompanion.nvim",
    -- 你也可以改成 VeryLazy 或 BufRead 後載入
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-treesitter/nvim-treesitter",
      -- 可選：更漂亮的浮窗輸入 UX（LazyVim 通常已有）
      "stevearc/dressing.nvim",
      {
        "nvim-mini/mini.diff",
        config = function()
          local diff = require("mini.diff")
          diff.setup()
        end,
      },
      {
        "folke/snacks.nvim",
        opts = {
          statusline = { enabled = false },  -- 你用 lualine，關掉這個
          layout = { enabled = true },
          picker     = {
            enabled = true ,
            -- 用比較像 Demo 的簡潔佈局
            layout  = { preset = "telescope" },     -- 其他可試 "dropdown" / "minimal"
            -- 有些版本提供格式選項（有就打開），讓清單以表格呈現
          },   -- 只給 CodeCompanion 的選單用
          input      = { enabled = true },   -- 只給 CodeCompanion 的輸入框用
          notifier   = { enabled = false },   -- 可選
          ui = { border = "rounded", backdrop = 0.9 },
        },
      },
    },
    cmd = { "CodeCompanion", "CodeCompanionChat", "CodeCompanionActions" },
    opts = {
      language = "Chinese",
      memory = {
        paths = { "~/.config/nvim/codecompanion/rules" },
        opts = {
          chat = { default_memory = { "default", "zh" } },
          inline = { default_memory = { "default", "zh" } },
        },
      },
      -- 直接指定使用 Copilot 當後端；符合「公司只買了 Copilot」的場景
      strategies = {
        chat = {
            adapter = {
              model = "claude-sonnet-4.5",
              name = "copilot"
            },
        },
        inline = {
          adapter = {
            model = "claude-sonnet-4.5",
            name = "copilot"
          },
          keymaps = {
            accept_change = {
              modes = { n = "ga" }, -- Remember this as DiffAccept
            },
            reject_change = {
              modes = { n = "gr" }, -- Remember this as DiffReject
            },
            always_accept = {
              modes = { n = "gy" }, -- Remember this as DiffYolo
            },
          },
        },
      },
      -- 推薦：保留乾淨 UI
      display = {
        diff = {
          enabled = true,
          -- Specifies the diff provider to use. Options: 'mini_diff', 'split', or 'inline'.
          provider = "inline", -- mini_diff|split|inline
        },
        chat = {
          show_settings = true,
        },
        action_palette = {
          width = 95,
          height = 10,
          prompt = "Prompt ", -- Prompt used for interactive LLM calls
          provider = "snacks", -- Can be "default", "telescope", "fzf_lua", "mini_pick" or "snacks". If not specified, the plugin will autodetect installed providers.
          opts = {
            show_default_actions = true, -- Show the default actions in the action palette?
            show_default_prompt_library = true, -- Show the default prompt library in the action palette?
            title = "CodeCompanion actions", -- The title of the action palette
          },
        },
      },

      -- 你也可以在這裡自定快捷鍵與指令模板（prompt library）
    },
    keys = {
      -- 開聊天（側邊/浮窗，由 CodeCompanion 決定，可再調整）
      { "<leader>ac",
        function ()
            require("codecompanion").chat(
              {
                window_opts = {
                  layout = "float",
                  width = 0.8
                },
              }
            )
        end,
        desc = "AI Chat (CodeCompanion)"
      },
      -- 視覺模式下對選區做改寫（Inline Assistant）
      {
        "<leader>ai",
        mode = { "v" },
        function()
          -- 把「:'<,'>CodeCompanionInline<CR>」送進命令列
          vim.api.nvim_feedkeys(
            vim.api.nvim_replace_termcodes(":'<,'>CodeCompanion<CR>", true, false, true),
            "nx!",  -- normal + keep selection context + remain insert mode with x
            false
          )
        end,
        desc = "AI Inline on Selection (CodeCompanion)",
      },
      -- 打開動作面板（檔案/選區的一鍵任務）
      { "<leader>aa", "<cmd>CodeCompanionActions<cr>", desc = "AI Actions (CodeCompanion)" },
    },
  },
  {
    "CopilotC-Nvim/CopilotChat.nvim",
    branch = "main",
    dependencies = {
      { "zbirenbaum/copilot.lua" }, -- or github/copilot.vim
      { "nvim-lua/plenary.nvim" }, -- for curl, log wrapper
    },
    event = "VeryLazy",
    opts = {
      model = 'gpt-5',
      debug = true, -- Enable debugging
      -- See Configuration section for rest
      -- default window options
      window = {
        layout = 'float', -- 'vertical', 'horizontal', 'float'
        -- Options below only apply to floating windows
        relative = 'editor', -- 'editor', 'win', 'cursor', 'mouse'
        border = 'single', -- 'none', single', 'double', 'rounded', 'solid', 'shadow'
        width = 0.8, -- fractional width of parent
        height = 0.6, -- fractional height of parent
        row = nil, -- row position of the window, default is centered
        col = nil, -- column position of the window, default is centered
        title = 'Copilot Chat', -- title of chat window
        footer = nil, -- footer of chat window
        zindex = 1, -- determines if window is on top or below other floating windows
      },
    },
  },
  {
    "coder/claudecode.nvim",
    dependencies = { "folke/snacks.nvim" },
    lazy = false, -- 強制立即加載，不要延遲
    opts = {
      terminal_cmd = "~/.local/bin/claude", -- Point to local installation
      env = {
        -- Claude 看到 TMUX 會把滑鼠複製的 OSC 52 包成 tmux passthrough（ESC P tmux;...），
        -- 但它其實跑在 nvim 的 :terminal 裡，nvim 看不懂這種包裝，會印出 52;c;<base64> 亂碼。
        -- 清掉 TMUX 讓 Claude 送一般的 OSC 52，nvim 會自己轉給 clipboard provider。
        TMUX = "",
        TMUX_PANE = "",
        -- nvim 裡的 Claude 固定用 classic renderer（不進 alternate screen）：
        -- 對話會留在 terminal buffer 的 scrollback 裡，normal mode 可以用 k / <C-u> / gg / ? 捲動、搜尋歷史，
        -- 滑鼠滾輪也會捲 nvim 的 buffer。tmux 裡直接開的 claude 不受影響，照樣用 settings.json 的 fullscreen。
        CLAUDE_CODE_DISABLE_ALTERNATE_SCREEN = "1",
      },
      terminal = {
        ---@module "snacks"
        ---@type snacks.win.Config|{}
        snacks_win_opts = {
          -- classic renderer 在視窗收起時也會重畫輸入框（例如 IDE 整合通知「In xxx.lua」），
          -- 重新打開後輸入框常會錯位一行。打開時把 pty 縮 1 欄再改回來，送出 SIGWINCH 讓 Claude 重畫。
          -- 用 jobresize 只改 pty 大小，nvim 視窗本身不重新排版，所以幾乎不會閃。
          on_win = function(self)
            -- 先等 150ms：打開視窗當下 Claude 自己還會重畫一次（錯位就是那次造成的），
            -- 太早縮放會排在它前面，變成機率性跑版
            vim.defer_fn(function()
              local win, buf = self.win, self.buf
              if not (win and vim.api.nvim_win_is_valid(win) and buf and vim.api.nvim_buf_is_valid(buf)) then
                return
              end
              local chan = vim.bo[buf].channel
              if not chan or chan <= 0 then
                return
              end
              local w, h = vim.api.nvim_win_get_width(win), vim.api.nvim_win_get_height(win)
              pcall(vim.fn.jobresize, chan, w - 1, h)
              -- 要等 Claude 用縮小後的大小重畫完才改回來；太短（例如 30ms）它看到的大小沒變就不會重畫
              vim.defer_fn(function()
                pcall(vim.fn.jobresize, chan, w, h)
              end, 120)
            end, 150)
          end,
          position = "float",
          width = 0.8,
          height = 0.8,
          keys = {
            claude_hide = {
              ",ch",
              function(self)
                self:hide()
              end,
              mode = "t",
              desc = "Hide",
            },
            claude_normal = {
              "<C-]>",
              function()
                vim.cmd("stopinsert")
              end,
              mode = "t",
              desc = "Normal mode",
            },
            claude_nav_h = { "<C-h>", claude_nav("h"), mode = "t", desc = "Go to left window" },
            claude_nav_j = { "<C-j>", claude_nav("j"), mode = "t", desc = "Go to lower window" },
            claude_nav_k = { "<C-k>", claude_nav("k"), mode = "t", desc = "Go to upper window" },
            claude_nav_l = { "<C-l>", claude_nav("l"), mode = "t", desc = "Go to right window" },
          },
        },
      },
    },
    config = true,
    keys = {
      { ",ch", "<cmd>ClaudeCodeFocus<cr>", desc = "Claude Code", mode = { "n", "x" } },
      -- { "<leader>a", nil, desc = "AI/Claude Code" },
      -- { "<leader>ac", "<cmd>ClaudeCode<cr>", desc = "Toggle Claude" },
      -- { "<leader>af", "<cmd>ClaudeCodeFocus<cr>", desc = "Focus Claude" },
      -- { "<leader>ar", "<cmd>ClaudeCode --resume<cr>", desc = "Resume Claude" },
      -- { "<leader>aC", "<cmd>ClaudeCode --continue<cr>", desc = "Continue Claude" },
      -- { "<leader>am", "<cmd>ClaudeCodeSelectModel<cr>", desc = "Select Claude model" },
      -- { "<leader>ab", "<cmd>ClaudeCodeAdd %<cr>", desc = "Add current buffer" },
      -- { "<leader>as", "<cmd>ClaudeCodeSend<cr>", mode = "v", desc = "Send to Claude" },
      -- {
      --   "<leader>as",
      --   "<cmd>ClaudeCodeTreeAdd<cr>",
      --   desc = "Add file",
      --   ft = { "NvimTree", "neo-tree", "oil", "minifiles", "netrw" },
      -- },
      -- Diff management
      --{ "<leader>aa", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Accept diff" },
      --{ "<leader>ad", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "Deny diff" },
    },
  }
}

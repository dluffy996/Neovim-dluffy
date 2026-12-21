-- 调试：nvim-dap + dap-ui + 虚拟文本 + C/C++ LLDB + Lua OSV
-- Java 适配器由 nvim-jdtls 自动注册，见 java.lua
return {
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      {
        "rcarriga/nvim-dap-ui",
        dependencies = { "nvim-neotest/nvim-nio" },
      },
      "theHamsta/nvim-dap-virtual-text",
    },
    config = function()
      local dap = require("dap")
      local dapui = require("dapui")

      -- lldb-dap 对系统库/入口帧会输出无害的 "warning:"，不往 REPL 里刷
      dap.defaults.fallback.on_output = function(session, body)
        if body.category == "telemetry" then
          return
        end
        local is_lldb = session.config and session.config.type == "lldb"
        if is_lldb and body.output and body.output:find("warning:", 1, true) then
          return
        end
        require("dap").repl.append(body.output, "$", { newline = false })
      end

      dapui.setup()
      require("nvim-dap-virtual-text").setup()

      -- 断点/当前行标记
      vim.fn.sign_define("DapBreakpoint", {
        text = "●",
        texthl = "DiagnosticError",
      })
      vim.fn.sign_define("DapBreakpointCondition", {
        text = "◆",
        texthl = "DiagnosticWarn",
      })
      vim.fn.sign_define("DapLogPoint", {
        text = "◆",
        texthl = "DiagnosticInfo",
      })
      vim.fn.sign_define("DapStopped", {
        text = "▶",
        texthl = "DiagnosticOk",
        linehl = "DapStoppedLine",
      })
      vim.api.nvim_set_hl(0, "DapStoppedLine", { link = "Visual" })

      -- 调试开始/结束时自动开关 UI
      dap.listeners.after.event_initialized["dapui_config"] = function()
        dapui.open()
      end
      dap.listeners.before.event_terminated["dapui_config"] = function()
        dapui.close()
      end
      dap.listeners.before.event_exited["dapui_config"] = function()
        dapui.close()
      end

      ----------------------------------------------------------------------
      -- C / C++：固定使用 lldb-dap
      ----------------------------------------------------------------------
      dap.adapters.lldb = {
        type = "executable",
        command = "lldb-dap",
        name = "lldb",
        options = {
          -- lldb-dap 首次初始化可能超过默认 4 秒
          initialize_timeout_sec = 20,
          disconnect_timeout_sec = 10,
        },
      }

      -- 走进 libc 等系统帧时，lldb 报的行号可能超出头文件实际行数，
      -- nvim-dap 会弹 "Adapter reported frame ... Invalid cursor line"。
      -- 在 dap.utils.notify 层过滤这一条，避免和 noice 的 vim.notify 抢占。
      local dap_utils = require("dap.utils")
      if not dap_utils._dluffy_frame_warn_filter then
        dap_utils._dluffy_frame_warn_filter = true
        local orig_notify = dap_utils.notify
        dap_utils.notify = function(msg, level)
          if type(msg) == "string" and msg:find("Adapter reported frame", 1, true) then
            return
          end
          return orig_notify(msg, level)
        end
      end

      -- 当前文件所在目录，避免从 ~ 启动 nvim 时默认路径落在 home
      local function buffer_dir()
        local name = vim.api.nvim_buf_get_name(0)
        if name == "" then
          return vim.fn.getcwd()
        end
        return vim.fn.fnamemodify(name, ":p:h")
      end

      -- 常见编译产物：同目录同名、a.out、build/同名
      local function default_program()
        local dir = buffer_dir()
        local stem = vim.fn.expand("%:t:r")
        local candidates = {
          dir .. "/" .. stem,
          dir .. "/a.out",
          dir .. "/build/" .. stem,
        }
        for _, path in ipairs(candidates) do
          if vim.fn.filereadable(path) == 1 then
            return path
          end
        end
        return candidates[1]
      end

      local cpp_configs = {
        {
          name = "Launch executable",
          type = "lldb",
          request = "launch",
          program = function()
            local path = vim.fn.input("Path to executable: ", default_program(), "file")
            if vim.fn.filereadable(path) == 0 then
              vim.notify("可执行文件不存在：" .. path, vim.log.levels.ERROR)
            end
            return path
          end,
          cwd = function()
            return buffer_dir()
          end,
          stopOnEntry = false,
          args = {},
        },
        {
          name = "Attach to process",
          type = "lldb",
          request = "attach",
          pid = require("dap.utils").pick_process,
          cwd = function()
            return buffer_dir()
          end,
        },
      }

      dap.configurations.c = cpp_configs
      dap.configurations.cpp = cpp_configs
    end,
  },
  {
    "jbyuki/one-small-step-for-vimkind",
    dependencies = { "mfussenegger/nvim-dap" },
    config = function()
      local dap = require("dap")

      dap.adapters.nlua = function(callback, config)
        callback({
          type = "server",
          host = config.host or "127.0.0.1",
          port = config.port or 8086,
        })
      end

      dap.configurations.lua = {
        {
          type = "nlua",
          request = "attach",
          name = "Attach to OSV (127.0.0.1:8086)",
          host = "127.0.0.1",
          port = 8086,
        },
      }
    end,
  },
}

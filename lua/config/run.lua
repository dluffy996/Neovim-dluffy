--- 快速编译/运行：Java、C/C++、Lua
local M = {}

local function q(str)
  return vim.fn.shellescape(str)
end

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.WARN)
end

local function buffer_dir()
  local name = vim.api.nvim_buf_get_name(0)
  if name == "" then
    return vim.fn.getcwd()
  end
  return vim.fn.fnamemodify(name, ":p:h")
end

local function run_terminal(cmd, cwd)
  local width = math.max(50, math.floor(vim.o.columns * 0.8))
  local height = math.max(12, math.floor(vim.o.lines * 0.7))
  local row = math.max(0, math.floor((vim.o.lines - height) / 2) - 1)
  local col = math.max(0, math.floor((vim.o.columns - width) / 2))

  local buf = vim.api.nvim_create_buf(false, true)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = row,
    col = col,
    style = "minimal",
    border = "rounded",
    title = " Run ",
    title_pos = "center",
  })

  vim.fn.termopen({ "sh", "-lc", cmd }, {
    cwd = cwd,
    on_exit = function(_, code)
      vim.schedule(function()
        if vim.api.nvim_win_is_valid(win) then
          vim.api.nvim_win_set_config(win, {
            title = " Run (exit " .. code .. ") ",
            title_pos = "center",
          })
        end
      end)
    end,
  })

  vim.cmd("startinsert")

  -- 终端正常模式按 q 关闭浮动窗口；插入模式先 Esc
  vim.keymap.set("n", "q", function()
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
  end, { buffer = buf, desc = "关闭运行窗口" })
end

local function find_up(start, names)
  local dir = start
  while dir and dir ~= "/" do
    for _, name in ipairs(names) do
      if vim.fn.filereadable(dir .. "/" .. name) == 1 then
        return dir, name
      end
    end
    local parent = vim.fn.fnamemodify(dir, ":h")
    if parent == dir then
      break
    end
    dir = parent
  end
  return nil, nil
end

local function relative_to(path, root)
  if path == root then
    return "."
  end
  local prefix = root .. "/"
  if path:sub(1, #prefix) == prefix then
    return path:sub(#prefix + 1)
  end
  return path
end

---------------------------------------------------------------------------
-- Java
---------------------------------------------------------------------------
local function java_class_info(path)
  local lines = vim.fn.readfile(path)
  local package = ""
  local has_main = false
  for _, line in ipairs(lines) do
    local p = line:match("^%s*package%s+([%w_%.]+)")
    if p then
      package = p
    end
    if line:match("static%s+void%s+main%s*%(") then
      has_main = true
    end
  end
  local class = vim.fn.fnamemodify(path, ":t:r")
  local full = package ~= "" and (package .. "." .. class) or class
  return full, has_main
end

local function java_main_in(dir)
  local files = vim.fn.glob(dir .. "/src/main/java/**/*.java", false, true)
  if #files == 0 then
    files = vim.fn.glob(dir .. "/**/*.java", false, true)
  end

  local current = vim.api.nvim_buf_get_name(0)
  local current_class, current_has_main = java_class_info(current)
  if current_has_main then
    return current_class
  end

  for _, path in ipairs(files) do
    local class, has_main = java_class_info(path)
    if has_main then
      return class
    end
  end
  return nil
end

local function java_gradle(buf_dir)
  local root = find_up(buf_dir, { "settings.gradle.kts", "settings.gradle" })
  if not root or vim.fn.filereadable(root .. "/gradlew") == 0 then
    return false
  end

  -- 找到最近的 application 模块；没有就退回 build
  local module_dir, build_name = find_up(buf_dir, { "build.gradle.kts", "build.gradle" })
  local has_application = false
  local module = root
  if module_dir and module_dir:sub(1, #root) == root then
    local content = table.concat(vim.fn.readfile(module_dir .. "/" .. build_name), "\n")
    if content:find("application", 1, true) or content:find("mainClass", 1, true) then
      has_application = true
      module = module_dir
    end
  end

  local rel = relative_to(module, root)
  local wrapper = q(root .. "/gradlew")
  local project_arg = (rel ~= "" and rel ~= ".") and (" -p " .. q(rel)) or ""

  if has_application then
    run_terminal(wrapper .. project_arg .. " run --console=plain", root)
    return true
  end

  -- 普通 java 插件没有 run task：注入一个临时 JavaExec task，编译后运行 main
  local main_class = java_main_in(module)
  if not main_class then
    notify("Gradle 项目没有 application 插件，也没找到 main 类，只执行 build")
    run_terminal(wrapper .. project_arg .. " build --console=plain", root)
    return true
  end

  local init_script = vim.fn.stdpath("cache") .. "/gradle-run-main.init.gradle"
  vim.fn.writefile({
    "gradle.allprojects {",
    "  plugins.withId('java') {",
    "    tasks.register('runMain', JavaExec) {",
    "      dependsOn('classes')",
    "      classpath = sourceSets.main.runtimeClasspath",
    "      mainClass.set(providers.gradleProperty('mainClass'))",
    "    }",
    "  }",
    "}",
  }, init_script)

  run_terminal(
    wrapper
      .. project_arg
      .. " --init-script "
      .. q(init_script)
      .. " runMain -PmainClass="
      .. q(main_class)
      .. " --console=plain",
    root
  )
  return true
end

local function java_run()
  local buf_dir = buffer_dir()
  if java_gradle(buf_dir) then
    return
  end

  local source_root = buf_dir
  if vim.fn.isdirectory(buf_dir .. "/src/main/java") == 1 then
    source_root = buf_dir .. "/src/main/java"
  end

  local files = vim.fn.glob(source_root .. "/**/*.java", false, true)
  if #files == 0 then
    notify("没有找到 Java 源文件：" .. source_root, vim.log.levels.ERROR)
    return
  end

  local current = vim.api.nvim_buf_get_name(0)
  local main_class, current_has_main = java_class_info(current)
  if not current_has_main then
    for _, path in ipairs(files) do
      local class, has_main = java_class_info(path)
      if has_main then
        main_class = class
        break
      end
    end
  end

  local out = buf_dir .. "/build/java"
  local parts = {
    "mkdir -p " .. q(out),
    "javac -encoding UTF-8 -d " .. q(out),
  }
  for _, path in ipairs(files) do
    parts[2] = parts[2] .. " " .. q(path)
  end
  parts[3] = "java -cp " .. q(out) .. " " .. q(main_class)
  run_terminal(table.concat(parts, " && "), buf_dir)
end

---------------------------------------------------------------------------
-- C / C++
---------------------------------------------------------------------------
local function c_run()
  local dir = buffer_dir()
  local sources = {}
  for _, pattern in ipairs({ "/**/*.c", "/**/*.cpp", "/**/*.cc", "/**/*.cxx" }) do
    for _, path in ipairs(vim.fn.glob(dir .. pattern, false, true)) do
      if not path:find("/build/", 1, true) and not path:find("/out/", 1, true) then
        sources[#sources + 1] = path
      end
    end
  end

  if #sources == 0 then
    notify("没有找到 C/C++ 源文件：" .. dir, vim.log.levels.ERROR)
    return
  end

  local include = { "-I" .. dir }
  if vim.fn.isdirectory(dir .. "/include") == 1 then
    include[#include + 1] = "-I" .. dir .. "/include"
  end
  local include_flags = table.concat(vim.tbl_map(q, include), " ")

  local build_dir = dir .. "/build"
  local obj_dir = build_dir .. "/obj"
  local binary = build_dir .. "/" .. vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":t:r")
  local objects = {}
  local has_cpp = false
  local cmds = { "mkdir -p " .. q(obj_dir) }

  for i, src in ipairs(sources) do
    local is_c = src:match("%.c$") ~= nil
    local compiler = is_c and "clang" or "clang++"
    local std = is_c and "-std=c17" or "-std=c++17"
    if not is_c then
      has_cpp = true
    end
    local obj = obj_dir .. "/" .. i .. ".o"
    objects[#objects + 1] = obj
    cmds[#cmds + 1] = table.concat({
      compiler,
      "-g",
      "-O0",
      std,
      include_flags,
      "-c",
      q(src),
      "-o",
      q(obj),
    }, " ")
  end

  local linker = has_cpp and "clang++" or "clang"
  cmds[#cmds + 1] = linker .. " " .. table.concat(vim.tbl_map(q, objects), " ") .. " -o " .. q(binary)
  cmds[#cmds + 1] = q(binary)

  run_terminal(table.concat(cmds, " && "), dir)
end

---------------------------------------------------------------------------
-- Lua
---------------------------------------------------------------------------
local function lua_run()
  local file = vim.api.nvim_buf_get_name(0)
  if file == "" then
    notify("当前 buffer 没有文件名", vim.log.levels.ERROR)
    return
  end

  local dir = vim.fn.fnamemodify(file, ":p:h")
  local content = table.concat(vim.fn.readfile(file, "", 200), "\n")
  local needs_nvim = content:find("vim%.") ~= nil or content:find("require%s*%(%s*[\"']vim") ~= nil

  local interpreter
  if needs_nvim then
    interpreter = "nvim --clean -l"
  elseif vim.fn.executable("lua") == 1 then
    interpreter = "lua"
  elseif vim.fn.executable("luajit") == 1 then
    interpreter = "luajit"
  else
    interpreter = "nvim --clean -l"
  end

  local lua_path = dir .. "/?.lua;" .. dir .. "/?/init.lua;;"
  local cmd = "LUA_PATH=" .. q(lua_path) .. " " .. interpreter .. " " .. q(file)
  run_terminal(cmd, dir)
end

function M.run()
  local ft = vim.bo.filetype
  if ft == "java" then
    java_run()
  elseif ft == "c" or ft == "cpp" then
    c_run()
  elseif ft == "lua" then
    lua_run()
  else
    notify("F6 目前只支持 Java、C、C++、Lua，当前 filetype: " .. ft)
  end
end

return M

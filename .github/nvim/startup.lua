-- Load with `nvim --headless --cmd "luafile <this>"`: --cmd runs before
-- init.lua, so notifications raised while the config loads are captured too.
local messages = {}
local notify = vim.notify
vim.notify = function(msg, level, opts)
  table.insert(
    messages,
    { msg = tostring(msg), level = level or vim.log.levels.INFO }
  )
  return notify(msg, level, opts)
end

local function summary(lines)
  local path = os.getenv("GITHUB_STEP_SUMMARY")
  if not path or #lines == 0 then
    return
  end
  local f = assert(io.open(path, "a"))
  f:write("### nvim startup warnings\n\n", table.concat(lines, "\n"), "\n")
  f:close()
end

vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function()
    vim.cmd("Lazy! load all")
    -- Let plugins flush notifications they scheduled while loading
    vim.wait(2000)

    local errors, warnings = {}, {}
    for _, m in ipairs(messages) do
      if m.level >= vim.log.levels.ERROR then
        table.insert(errors, m.msg)
      elseif m.level == vim.log.levels.WARN then
        table.insert(warnings, "- " .. m.msg:gsub("\n", " "))
      end
    end
    -- Not v:errmsg: it's also set by errors plugins deliberately `silent!`
    local history = vim.api.nvim_exec2("messages", { output = true }).output
    for _, line in ipairs(vim.split(history, "\n")) do
      if line:match("^E%d+:") or line:match("^Error") then
        table.insert(errors, line)
      end
    end
    summary(warnings)

    if #errors > 0 then
      io.stderr:write(table.concat(errors, "\n") .. "\n")
      vim.cmd.cquit(1)
    end
    vim.cmd("qall!")
  end,
})

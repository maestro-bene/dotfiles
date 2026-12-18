local M = {}

local state
local cache_path
local timer

local colors = {
  success = "#a6e3a1",
  failed = "#f38ba8",
  running = "#89b4fa",
  warning = "#f9e2af",
  neutral = "#a6adc8",
}

-- Résolution uniquement à l'initialisation et lors d'un changement de cwd.
local function locate()
  cache_path = nil
  state = nil

  local gitdir = vim.fn.systemlist({
    "git", "rev-parse", "--path-format=absolute", "--git-common-dir",
  })

  if vim.v.shell_error ~= 0 or not gitdir[1] then
    return
  end

  local config = vim.fn.systemlist({
    "git", "config", "--get", "ciwatch.branch",
  })

  local mode = "auto"

  if vim.v.shell_error == 0 and config[1] and config[1] ~= "" then
    mode = config[1]
  end

  if mode ~= "auto" and mode ~= "dev" and mode ~= "main" then
    return
  end

  cache_path = gitdir[1] .. "/ci-watch-" .. mode .. ".json"
end

local function update()
  state = nil

  local file = cache_path and io.open(cache_path, "r")
  if file then
    local content = file:read("*a")
    file:close()

    local ok, decoded = pcall(vim.json.decode, content)

    if ok
        and type(decoded) == "table"
        and type(decoded.status) == "string"
        and type(decoded.checked_at) == "number"
        and type(decoded.branch) == "string"
    then
      state = decoded

      -- Détecter un surveillant arrêté ou un cache trop ancien.
      if os.time() - state.checked_at > 120 then
        state.status = "stale"
        state.failed = false
      end
    end
  end

  require("lualine").refresh({
    place = { "statusline" },
  })
end

function M.has_status()
  return state ~= nil
end

function M.status()
  if not state then
    return ""
  end

  local status = state.failed and "failed" or state.status

  local icons = {
    success = "",
    failed = "",
    running = "",
    pending = "",
    preparing = "",
    created = "",
    waiting_for_resource = "",
    scheduled = "",
    canceled = "",
    skipped = "",
    manual = "",
    api_error = "",
    stale = "",
    none = "",
  }

  return ("  %s %s"):format(state.branch, icons[status] or "")
end

function M.color()
  if not state then
    return { fg = colors.neutral }
  end

  local status = state.failed and "failed" or state.status

  local mapping = {
    success = colors.success,
    failed = colors.failed,
    running = colors.running,
    pending = colors.running,
    preparing = colors.running,
    api_error = colors.warning,
    stale = colors.warning,
  }

  return { fg = mapping[status] or colors.neutral }
end

function M.setup()
  if timer then
    return
  end

  locate()
  update()

  local group = vim.api.nvim_create_augroup("CiStatus", { clear = true })

  vim.api.nvim_create_autocmd("DirChanged", {
    group = group,
    callback = function()
      locate()
      update()
    end,
  })

  timer = assert(vim.uv.new_timer())
  timer:start(2000, 2000, vim.schedule_wrap(update))

  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    once = true,
    callback = function()
      timer:stop()
      timer:close()
    end,
  })
end

return M

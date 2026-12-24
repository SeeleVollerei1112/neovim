local root = os.getenv("LOCALAPPDATA")
if root then
  local script = root:gsub("\\", "/") .. "/nvim-data/lazy/eggitor.nvim/resume.vim"
  rex.set("resume.trust.eggitor", {
    command = { "nvim.exe", "-S", script },
  })
end

require("rex-draft-single")

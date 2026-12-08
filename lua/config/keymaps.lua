local map = vim.keymap.set

map("i", "jj", "<Esc>", { desc = "Exit insert mode" })

map("n", "<leader>w", "<cmd>write<cr>", { desc = "Save file" })
map("n", "<leader>q", "<cmd>quit<cr>", { desc = "Quit window" })
map("n", "<leader>ff", "<cmd>Telescope find_files<cr>", { desc = "Find files" })
map("n", "<leader>fg", "<cmd>Telescope live_grep<cr>", { desc = "Search in files" })
map("n", "<leader>fb", "<cmd>Telescope buffers<cr>", { desc = "Find buffers" })
map("n", "<leader>fh", "<cmd>Telescope help_tags<cr>", { desc = "Find help" })
map("n", "<leader>e", "<cmd>NvimTreeToggle<cr>", { desc = "Toggle file explorer" })
map("n", "<leader>fm", function()
  require("conform").format({ async = true, lsp_format = "fallback" })
end, { desc = "Format file" })

map("n", "<Esc>", "<cmd>nohlsearch<cr>", { desc = "Clear search highlight" })

-- diagnostics
map("n", "<leader>dd", vim.diagnostic.open_float, { desc = "Show line diagnostics" })
map("n", "]d", function() vim.diagnostic.jump({ count = 1, float = true }) end, { desc = "Next diagnostic" })
map("n", "[d", function() vim.diagnostic.jump({ count = -1, float = true }) end, { desc = "Previous diagnostic" })
map("n", "<leader>dl", vim.diagnostic.setloclist, { desc = "Diagnostics to location list" })

-- gitsigns
local function gitsigns()
  return require("gitsigns")
end
map("n", "]h", function() gitsigns().nav_hunk("next") end, { desc = "Next git hunk" })
map("n", "[h", function() gitsigns().nav_hunk("prev") end, { desc = "Previous git hunk" })
map("n", "<leader>hp", function() gitsigns().preview_hunk() end, { desc = "Preview hunk diff" })
map("n", "<leader>hs", function() gitsigns().stage_hunk() end, { desc = "Stage hunk" })
map("n", "<leader>hr", function() gitsigns().reset_hunk() end, { desc = "Reset hunk" })
map("n", "<leader>hb", function() gitsigns().blame_line({ full = true }) end, { desc = "Blame line" })
map("n", "<leader>hd", function() gitsigns().diffthis() end, { desc = "Diff file against index" })

-- diffview
map("n", "<leader>gd", "<cmd>DiffviewOpen<cr>", { desc = "Open git diff view" })
map("n", "<leader>gc", "<cmd>DiffviewClose<cr>", { desc = "Close git diff view" })
map("n", "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", { desc = "File git history" })

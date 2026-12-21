-- Detect tmux config files. Neovim already handles .tmux.conf, tmux.conf and
-- tmux*.conf; this adds anything under ~/.tmux/ (recursively), which would
-- otherwise be guessed as `conf`.
vim.filetype.add({ pattern = { [".*/%.tmux/.*%.conf"] = "tmux" } })

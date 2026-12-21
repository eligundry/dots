"===============================================================================
" File: tmux.vim
" Author: Eli Gundry <eligundry@gmail.com>
" Description: Detect Tmux config files
"===============================================================================

autocmd BufRead,BufNewFile .tmux.conf,tmux.conf,tmuxline.conf setfiletype tmux
" Anything under ~/.tmux/ (recursively). Registered with vim.filetype.add so it
" beats the built-in *.conf detection instead of racing it.
lua vim.filetype.add({ pattern = { [".*/%.tmux/.*%.conf"] = "tmux" } })

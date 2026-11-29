{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.nixd ];

  programs.vim = {
    enable = true;
    defaultEditor = true;
    package = pkgs.vim-full.customize {
      name = "vim";

      vimrcConfig.packages.myPlugins = with pkgs.vimPlugins; {
        start = [ indentLine vim-lsp asyncomplete-vim asyncomplete-lsp-vim ];
      };

      vimrcConfig.customRC = ''
        set nocompatible
        set backspace=indent,eol,start
        syntax enable

        " Options
        filetype plugin indent on
        set tabstop=2
        set shiftwidth=2
        set softtabstop=2
        set expandtab
        set autoindent
        set smartindent
        set termguicolors
        set nowrap
        set sidescrolloff=8
        set sidescroll=1

        " Mouse
        set mouse=a
        if has('mouse_sgr')
          set ttymouse=sgr
        endif

        " Autopairs
        inoremap ( ()<Left>
        inoremap { {}<Left>
        inoremap [ []<Left>
        inoremap " ""<Left>
        inoremap ' '''<Left>

        " Completion popup: Tab/Shift-Tab to move, Enter to accept
        set completeopt=menuone,noinsert,noselect
        set shortmess+=c

        inoremap <expr> <Tab>   pumvisible() ? "\<C-n>" : "\<Tab>"
        inoremap <expr> <S-Tab> pumvisible() ? "\<C-p>" : "\<S-Tab>"
        inoremap <expr> <CR>
          \ pumvisible() && complete_info(['selected']).selected != -1 ? "\<C-y>" :
          \ getline('.')[col('.')-2:col('.')-1] ==# '{}' ? "\<CR>\<Esc>O" : "\<CR>"

        " Theme
        set number
        set background=dark
        highlight Normal guibg=#000000
        highlight NormalNC guibg=#000000
        set cursorline

        augroup SuiseiVim
          autocmd!
          autocmd ColorScheme * highlight CursorLineNr guifg=#5EBCF6 gui=bold
          autocmd ColorScheme * highlight NonText guifg=#5EBCF6
          autocmd ColorScheme * highlight CursorLine guibg=#161616
        augroup END

        highlight LineNr guifg=#5EBCF6
        highlight CursorLineNr guifg=#5EBCF6 gui=bold cterm=bold
        highlight CursorLine guibg=#161616 gui=NONE cterm=NONE
        highlight NonText guifg=#5EBCF6
        highlight SignColumn guibg=#000000

        " Completion popup colors
        highlight Pmenu      guifg=#cccccc guibg=#161616
        highlight PmenuSel   guifg=#000000 guibg=#5EBCF6 gui=bold
        highlight PmenuSbar  guibg=#161616
        highlight PmenuThumb guibg=#5EBCF6
        highlight link PmenuKind      Pmenu
        highlight link PmenuKindSel   PmenuSel
        highlight link PmenuExtra     Pmenu
        highlight link PmenuExtraSel  PmenuSel

        " Diagnostic signs
        highlight LspErrorText   guifg=#ff5555 guibg=#000000
        highlight LspWarningText guifg=#ffb86c guibg=#000000

        " indentLine
        let g:indentLine_char = '│'
        let g:indentLine_color_gui = '#2a2a2a'

        " vim-lsp
        let g:lsp_diagnostics_virtual_text_enabled = 0
        let g:lsp_diagnostics_echo_cursor = 1
        " Debugging (uncomment if something misbehaves):
        " let g:lsp_log_verbose = 1
        " let g:lsp_log_file = '/tmp/vim-lsp.log'

        augroup LspNixd
          autocmd!
          if executable('nixd')
            autocmd User lsp_setup call lsp#register_server({
              \ 'name': 'nixd',
              \ 'cmd': {server_info->['nixd']},
              \ 'allowlist': ['nix'],
              \ 'workspace_config': {'nixd': {
              \   'nixpkgs': {'expr': 'import <nixpkgs> { }'},
              \   'options': {'nixos': {
              \     'expr': '(import <nixpkgs/nixos> { configuration = {}; }).options'
              \   }}
              \ }},
              \ })
          endif
        augroup END

        function! s:on_lsp_buffer_enabled() abort
          setlocal omnifunc=lsp#complete
          setlocal signcolumn=yes
          nmap <buffer> gd <plug>(lsp-definition)
          nmap <buffer> gr <plug>(lsp-references)
          nmap <buffer> K  <plug>(lsp-hover)
          nmap <buffer> <leader>rn <plug>(lsp-rename)
          nmap <buffer> [g <plug>(lsp-previous-diagnostic)
          nmap <buffer> ]g <plug>(lsp-next-diagnostic)
        endfunction

        augroup LspInstall
          autocmd!
          autocmd User lsp_buffer_enabled call s:on_lsp_buffer_enabled()
        augroup END

        " Accepting environment.systemPackages becomes a with-pkgs template
        function! NixSystemPackagesTemplate() abort
          if empty(v:completed_item)
            return
          endif
          let l:m = matchlist(getline('.'), '^\(\s*\)environment\.systemPackages\s*\(=\s*\[.*\];\)\?\s*$')
          if empty(l:m)
            return
          endif
          let l:indent = l:m[1]
          let l:inner = l:indent . repeat(' ', shiftwidth())
          call setline('.', l:indent . 'environment.systemPackages = with pkgs; [')
          call append('.', [l:inner, l:indent . '];'])
          let l:target = line('.') + 1
          call timer_start(0, {-> cursor(l:target, len(l:inner) + 1)})
        endfunction

        augroup NixSnippets
          autocmd!
          autocmd CompleteDone *.nix call NixSystemPackagesTemplate()
        augroup END
      '';
    };
  };
}

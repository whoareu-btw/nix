{ pkgs, ... }:

{
  programs.vim = {
    enable = true;
    defaultEditor = true;
    package = pkgs.vim-full.customize {
      name = "vim";

      vimrcConfig.customRC = ''
        set nocompatible
        set backspace=indent,eol,start
        syntax enable

        " Core Options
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
        set updatetime=300

        " Mouse
        set mouse=a
        if has('mouse_sgr')
          set ttymouse=sgr
        endif

        " Autopairs (auto-close, skip-over closing chars, smart backspace, smart Enter)
        inoremap ( ()<Left>
        inoremap { {}<Left>
        inoremap [ []<Left>
        inoremap " ""<Left>
        inoremap ' '''<Left>

        inoremap <expr> ) getline('.')[col('.')-1] ==# ')' ? "\<Right>" : ")"
        inoremap <expr> } getline('.')[col('.')-1] ==# '}' ? "\<Right>" : "}"
        inoremap <expr> ] getline('.')[col('.')-1] ==# ']' ? "\<Right>" : "]"
        inoremap <expr> <BS> index(['()', '{}', '[]', '""'], getline('.')[col('.')-2:col('.')-1]) >= 0
          \ ? "\<Right>\<BS>\<BS>" : "\<BS>"

        " Completion popup: Tab/Shift-Tab to move, Enter to accept or expand {} / []
        set completeopt=menuone,noinsert,noselect
        set shortmess+=c

        inoremap <expr> <Tab>   pumvisible() ? "\<C-n>" : "\<Tab>"
        inoremap <expr> <S-Tab> pumvisible() ? "\<C-p>" : "\<S-Tab>"

        def s:ExpandPair()
          var lnum = line(".")
          var c = col(".")
          var line = getline(lnum)
          var before = strpart(line, 0, c - 1)
          var after = strpart(line, c - 1)
          var base_ws = repeat(" ", indent(lnum))
          var inner_ws = repeat(" ", indent(lnum) + shiftwidth())
          setline(lnum, before)
          append(lnum, [inner_ws, base_ws .. after])
          cursor(lnum + 1, len(inner_ws) + 1)
        enddef

        inoremap <expr> <CR>
          \ pumvisible() && complete_info(['selected']).selected != -1 ? "\<C-y>" :
          \ index(['{}', '[]'], getline('.')[col('.')-2:col('.')-1]) >= 0 ? "\<C-o>:call \<SID>ExpandPair()\<CR>" : "\<CR>"

        " Theme
        set number
        set background=dark
        highlight Normal guibg=#282C34
        highlight NormalNC guibg=#282C34
        set cursorline

        augroup SuiseiVim
          autocmd!
          autocmd ColorScheme * highlight CursorLineNr guifg=#5EBCF6 gui=bold
          autocmd ColorScheme * highlight NonText guifg=#5EBCF6
          autocmd ColorScheme * highlight CursorLine guibg=#21252B
          autocmd ColorScheme * highlight Leadmultispace guifg=#f2f2f2
          autocmd ColorScheme * highlight IndentBlankGuide guifg=#f2f2f2
        augroup END

        highlight LineNr guifg=#5EBCF6
        highlight CursorLineNr guifg=#5EBCF6 gui=bold cterm=bold
        highlight CursorLine guibg=#21252B gui=NONE cterm=NONE
        highlight NonText guifg=#5EBCF6
        highlight SignColumn guibg=#282C34

        " Completion popup colors
        highlight Pmenu      guifg=#cccccc guibg=#21252B
        highlight PmenuSel   guifg=#282C34 guibg=#5EBCF6 gui=bold
        highlight PmenuSbar  guibg=#21252B
        highlight PmenuThumb guibg=#5EBCF6
        highlight link PmenuKind      Pmenu
        highlight link PmenuKindSel   PmenuSel
        highlight link PmenuExtra     Pmenu
        highlight link PmenuExtraSel  PmenuSel

        " Diagnostic signs
        highlight LspErrorText   guifg=#ff5555 guibg=#282C34 gui=bold
        highlight LspWarningText guifg=#ffb86c guibg=#282C34 gui=bold
        sign define LspError text=E texthl=LspErrorText
        sign define LspWarning text=W texthl=LspWarningText

        " =====================================================================
        " 1. Native Indent Guides (Indented Lines + Blank Lines, Zero Plugins)
        " =====================================================================
        set list
        set listchars=tab:│\ ,leadmultispace:│\ 
        highlight Leadmultispace guifg=#f2f2f2
        highlight SpecialKey guifg=#f2f2f2
        highlight IndentBlankGuide guifg=#f2f2f2

        if empty(prop_type_get('IndentBlankGuide'))
          call prop_type_add('IndentBlankGuide', {'highlight': 'IndentBlankGuide'})
        endif

        def s:UpdateIndentGuides()
          if &buftype != "" || !&modifiable
            return
          endif
          prop_remove({type: 'IndentBlankGuide', all: true})

          var sw = shiftwidth()
          if sw <= 0
            sw = 2
          endif

          var total = line("$")
          var lnum = 1
          while lnum <= total
            if getline(lnum) == ""
              var prev_l = prevnonblank(lnum - 1)
              var next_l = nextnonblank(lnum + 1)
              if prev_l > 0 && next_l > 0
                var prev_ind = indent(prev_l)
                var next_ind = indent(next_l)
                var prev_txt = trim(getline(prev_l))
                var target = min([prev_ind, next_ind])
                if prev_txt =~# '[\{\[\(]$'
                  target = max([prev_ind + sw, next_ind])
                endif

                if target > 0
                  var levels = target / sw
                  var guide = ""
                  var i = 0
                  while i < levels
                    if i > 0
                      guide ..= repeat(" ", sw - 1)
                    endif
                    guide ..= "│"
                    i += 1
                  endwhile
                  prop_add(lnum, 0, {type: "IndentBlankGuide", text: guide})
                endif
              endif
            endif
            lnum += 1
          endwhile
        enddef

        augroup NativeIndentGuides
          autocmd!
          autocmd BufEnter,TextChanged,InsertLeave * call s:UpdateIndentGuides()
        augroup END

        " =====================================================================
        " 2. Native Vim9script LSP Client + Autosuggestions for nixd
        " =====================================================================
        let s:lsp = {
          \ 'job': v:null,
          \ 'ready': v:false,
          \ 'buf': "",
          \ 'next_id': 1,
          \ 'pending': {},
          \ 'versions': {},
          \ 'diags': {},
          \ 'change_timer': -1,
          \ 'comp_timer': -1,
          \ }

        def s:NixdSettings(): dict<any>
          return {
            nixd: {
              nixpkgs: {expr: "import <nixpkgs> { }"},
              options: {
                nixos: {
                  expr: "(import <nixpkgs/nixos> { configuration = {}; }).options"
                }
              }
            }
          }
        enddef

        def s:BufUri(bufnr: number): string
          var path = fnamemodify(bufname(bufnr), ":p")
          if empty(path)
            return ""
          endif
          return "file://" .. path
        enddef

        def s:UriToBuf(uri: string): number
          var path = substitute(uri, '^file://', "", "")
          return bufnr(path)
        enddef

        def s:LspSend(payload: dict<any>)
          if s:lsp.job == v:null || job_status(s:lsp.job) != "run"
            return
          endif
          var body = json_encode(payload)
          var packet = "Content-Length: " .. strlen(body) .. "\r\n\r\n" .. body
          ch_sendraw(s:lsp.job, packet)
        enddef

        def s:LspNotify(method: string, params: dict<any>)
          s:LspSend({jsonrpc: "2.0", method: method, params: params})
        enddef

        def s:LspRequest(method: string, params: dict<any>, bufnr: number, extra: dict<any>): number
          var id = s:lsp.next_id
          s:lsp.next_id += 1
          s:lsp.pending[string(id)] = {method: method, bufnr: bufnr, extra: extra}
          s:LspSend({jsonrpc: "2.0", id: id, method: method, params: params})
          return id
        enddef

        def s:LspDidOpen(bufnr: number)
          if !s:lsp.ready || !bufloaded(bufnr)
            return
          endif
          var uri = s:BufUri(bufnr)
          if empty(uri) || has_key(s:lsp.versions, string(bufnr))
            return
          endif
          s:lsp.versions[string(bufnr)] = 1
          var text = join(getbufline(bufnr, 1, "$"), "\n") .. "\n"
          s:LspNotify("textDocument/didOpen", {
            textDocument: {
              uri: uri,
              languageId: "nix",
              version: 1,
              text: text
            }
          })
        enddef

        def s:LspDidChange(bufnr: number)
          if !s:lsp.ready || !has_key(s:lsp.versions, string(bufnr))
            return
          endif
          var uri = s:BufUri(bufnr)
          if empty(uri)
            return
          endif
          var ver = s:lsp.versions[string(bufnr)] + 1
          s:lsp.versions[string(bufnr)] = ver
          var text = join(getbufline(bufnr, 1, "$"), "\n") .. "\n"
          s:LspNotify("textDocument/didChange", {
            textDocument: {uri: uri, version: ver},
            contentChanges: [{text: text}]
          })
        enddef

        def s:LspKindLabel(kind: number): string
          if kind == 2 || kind == 3
            return "[fn]"
          elseif kind == 5 || kind == 10
            return "[opt]"
          elseif kind == 6
            return "[var]"
          elseif kind == 9
            return "[mod]"
          elseif kind == 14
            return "[kw]"
          endif
          return "[nix]"
        enddef

        def s:LspHandleCompletion(result: any, bufnr: number, extra: dict<any>)
          if mode() !=# "i" || bufnr("%") != bufnr || line(".") != extra.line
            return
          endif
          var raw_items: list<any> = []
          if type(result) == v:t_list
            raw_items = result
          elseif type(result) == v:t_dict
            raw_items = get(result, "items", [])
          endif
          if empty(raw_items)
            return
          endif

          # Recompute current word prefix so fast typing stays aligned
          var line = getline(".")
          var byte_col = col(".") - 1
          var start = byte_col
          while start > 0 && line[start - 1] =~# '[a-zA-Z0-9_-]'
            start -= 1
          endwhile
          var prefix = tolower(strpart(line, start, byte_col - start))

          var matches: list<dict<any>> = []
          for item in raw_items
            var label = get(item, "label", "")
            var word = get(item, "insertText", label)
            if !empty(prefix) && stridx(tolower(word), prefix) != 0
              continue
            endif
            var doc = get(item, "documentation", "")
            var info = type(doc) == v:t_dict ? get(doc, "value", "") : string(doc)
            add(matches, {
              word: word,
              abbr: label,
              menu: get(item, "detail", ""),
              kind: s:LspKindLabel(get(item, "kind", 0)),
              info: info,
              icase: 1
            })
          endfor

          if !empty(matches)
            complete(start + 1, matches)
          endif
        enddef

        def s:LspHandleDiagnostics(params: dict<any>)
          var bufnr = s:UriToBuf(get(params, "uri", ""))
          if bufnr <= 0
            return
          endif
          var diags = get(params, "diagnostics", [])
          s:lsp.diags[string(bufnr)] = diags

          execute("sign unplace * group=LspDiag buffer=" .. bufnr)
          var sign_id = 1
          for d in diags
            var lnum = d.range.start.line + 1
            var sev = get(d, "severity", 1)
            var name = sev == 1 ? "LspError" : "LspWarning"
            execute("sign place " .. sign_id .. " line=" .. lnum .. " name=" .. name .. " group=LspDiag buffer=" .. bufnr)
            sign_id += 1
          endfor

          if bufnr("%") == bufnr
            s:LspEchoCursorDiag()
          endif
        enddef

        def s:LspHandleHover(result: any)
          if type(result) != v:t_dict || !has_key(result, "contents")
            echomsg "No hover information"
            return
          endif
          var contents = result.contents
          var text = ""
          if type(contents) == v:t_string
            text = contents
          elseif type(contents) == v:t_dict
            text = get(contents, "value", "")
          elseif type(contents) == v:t_list
            var parts: list<string> = []
            for c in contents
              add(parts, type(c) == v:t_dict ? get(c, "value", "") : string(c))
            endfor
            text = join(parts, "\n---\n")
          endif
          if empty(trim(text))
            return
          endif
          popup_atcursor(split(text, "\n"), {
            border: [],
            padding: [0, 1, 0, 1],
            highlight: "Pmenu",
            borderhighlight: ["PmenuThumb"],
            maxwidth: 80,
            maxheight: 20,
            moved: "any"
          })
        enddef

        def s:LspHandleDefinition(result: any)
          var loc: dict<any> = {}
          if type(result) == v:t_list && !empty(result)
            loc = result[0]
          elseif type(result) == v:t_dict
            loc = result
          endif
          if empty(loc)
            echomsg "Definition not found"
            return
          endif
          var uri = get(loc, "uri", get(loc, "targetUri", ""))
          var range = get(loc, "range", get(loc, "targetSelectionRange", {}))
          var path = substitute(uri, '^file://', "", "")
          if empty(path)
            return
          endif
          execute("edit " .. fnameescape(path))
          if has_key(range, "start")
            cursor(range.start.line + 1, range.start.character + 1)
          endif
        enddef

        def s:LspHandleReferences(result: any)
          if type(result) != v:t_list || empty(result)
            echomsg "No references found"
            return
          endif
          var qf: list<dict<any>> = []
          for loc in result
            var path = substitute(get(loc, "uri", ""), '^file://', "", "")
            var lnum = loc.range.start.line + 1
            var col = loc.range.start.character + 1
            var lines = filereadable(path) ? readfile(path, "", lnum) : []
            var txt = len(lines) >= lnum ? trim(lines[lnum - 1]) : ""
            add(qf, {filename: path, lnum: lnum, col: col, text: txt})
          endfor
          setqflist(qf)
          copen
        enddef

        def s:LspHandleRename(result: any)
          if type(result) != v:t_dict
            return
          endif
          var changes = get(result, "changes", {})
          for [uri, edits] in items(changes)
            var path = substitute(uri, '^file://', "", "")
            execute("edit " .. fnameescape(path))
            # Sort edits bottom-to-top so line/col offsets remain valid
            sort(edits, (a, b) => a.range.start.line == b.range.start.line
              ? b.range.start.character - a.range.start.character
              : b.range.start.line - a.range.start.line)
            for e in edits
              var sl = e.range.start.line + 1
              var el = e.range.end.line + 1
              var line_txt = getline(sl)
              var before = strcharpart(line_txt, 0, e.range.start.character)
              var after = strcharpart(getline(el), e.range.end.character)
              var new_lines = split(before .. e.newText .. after, "\n", 1)
              if el > sl
                deletebufline("%", sl + 1, el)
              endif
              setline(sl, new_lines[0])
              if len(new_lines) > 1
                append(sl, new_lines[1 :])
              endif
            endfor
          endfor
        enddef

        def s:LspHandleMessage(msg: dict<any>)
          if has_key(msg, "id") && !has_key(msg, "method")
            var id_str = string(msg.id)
            if !has_key(s:lsp.pending, id_str)
              return
            endif
            var req = remove(s:lsp.pending, id_str)
            if has_key(msg, "error")
              return
            endif
            var res = get(msg, "result", v:null)
            if req.method == "initialize"
              s:lsp.ready = true
              s:LspNotify("initialized", {})
              s:LspNotify("workspace/didChangeConfiguration", {settings: s:NixdSettings()})
              for b in getbufinfo({bufloaded: 1})
                if getbufvar(b.bufnr, "&filetype") == "nix"
                  s:LspDidOpen(b.bufnr)
                endif
              endfor
            elseif req.method == "textDocument/completion"
              s:LspHandleCompletion(res, req.bufnr, req.extra)
            elseif req.method == "textDocument/hover"
              s:LspHandleHover(res)
            elseif req.method == "textDocument/definition"
              s:LspHandleDefinition(res)
            elseif req.method == "textDocument/references"
              s:LspHandleReferences(res)
            elseif req.method == "textDocument/rename"
              s:LspHandleRename(res)
            endif
          elseif has_key(msg, "method") && !has_key(msg, "id")
            if msg.method == "textDocument/publishDiagnostics"
              s:LspHandleDiagnostics(get(msg, "params", {}))
            endif
          elseif has_key(msg, "method") && has_key(msg, "id")
            if msg.method == "workspace/configuration"
              var count = len(get(get(msg, "params", {}), "items", []))
              var cfg_list: list<any> = []
              var i = 0
              while i < count
                add(cfg_list, s:NixdSettings().nixd)
                i += 1
              endwhile
              s:LspSend({jsonrpc: "2.0", id: msg.id, result: cfg_list})
            else
              s:LspSend({jsonrpc: "2.0", id: msg.id, result: v:null})
            endif
          endif
        enddef

        def s:LspOnOut(channel: channel, chunk: string)
          s:lsp.buf ..= chunk
          while true
            var hdr_end = stridx(s:lsp.buf, "\r\n\r\n")
            if hdr_end < 0
              break
            endif
            var header = strpart(s:lsp.buf, 0, hdr_end)
            var m = matchlist(header, 'Content-Length:\s*\(\d\+\)')
            if empty(m)
              s:lsp.buf = ""
              break
            endif
            var body_len = str2nr(m[1])
            var body_start = hdr_end + 4
            if strlen(s:lsp.buf) < body_start + body_len
              break
            endif
            var raw_body = strpart(s:lsp.buf, body_start, body_len)
            s:lsp.buf = strpart(s:lsp.buf, body_start + body_len)
            try
              var decoded = json_decode(raw_body)
              if type(decoded) == v:t_dict
                s:LspHandleMessage(decoded)
              endif
            catch
            endtry
          endwhile
        enddef

        def s:LspOnExit(job: job, status: number)
          s:lsp.job = v:null
          s:lsp.ready = false
          s:lsp.versions = {}
        enddef

        def s:LspEnsureStarted()
          if !executable("nixd")
            return
          endif
          if s:lsp.job != v:null && job_status(s:lsp.job) == "run"
            if s:lsp.ready
              s:LspDidOpen(bufnr("%"))
            endif
            return
          endif
          s:lsp.ready = false
          s:lsp.buf = ""
          s:lsp.pending = {}
          s:lsp.job = job_start(["nixd"], {
            in_mode: "raw",
            out_mode: "raw",
            err_mode: "raw",
            out_cb: s:LspOnOut,
            exit_cb: s:LspOnExit
          })
          s:LspRequest("initialize", {
            processId: getpid(),
            rootUri: "file://" .. getcwd(),
            capabilities: {
              textDocument: {
                synchronization: {didSave: true},
                completion: {completionItem: {snippetSupport: false}},
                hover: {contentFormat: ["plaintext", "markdown"]},
                publishDiagnostics: {}
              }
            }
          }, bufnr("%"), {})
        enddef

        def s:LspRequestCompletion()
          if mode() !=# "i" || !s:lsp.ready || &filetype != "nix"
            return
          endif
          var uri = s:BufUri(bufnr("%"))
          if empty(uri)
            return
          endif
          var line = getline(".")
          var byte_col = col(".") - 1
          var start = byte_col
          while start > 0 && line[start - 1] =~# '[a-zA-Z0-9_-]'
            start -= 1
          endwhile
          var char_col = strchars(strpart(line, 0, byte_col))
          s:LspRequest("textDocument/completion", {
            textDocument: {uri: uri},
            position: {line: line(".") - 1, character: char_col}
          }, bufnr("%"), {startcol: start + 1, line: line(".")})
        enddef

        def s:LspOnTextChangedI()
          if s:lsp.comp_timer != -1
            timer_stop(s:lsp.comp_timer)
          endif
          var line = getline(".")
          var byte_col = col(".") - 1
          if byte_col <= 0
            return
          endif
          var prev_char = strpart(line, byte_col - 1, 1)
          if prev_char !~# '[a-zA-Z0-9_.-]'
            return
          endif
          s:lsp.comp_timer = timer_start(100, (_: number) => s:LspRequestCompletion())
        enddef

        def s:LspOnTextChanged()
          var b = bufnr("%")
          if s:lsp.change_timer != -1
            timer_stop(s:lsp.change_timer)
          endif
          s:lsp.change_timer = timer_start(150, (_: number) => s:LspDidChange(b))
        enddef

        def s:LspEchoCursorDiag()
          var key = string(bufnr("%"))
          if !has_key(s:lsp.diags, key)
            return
          endif
          var cur_line = line(".") - 1
          for d in s:lsp.diags[key]
            if d.range.start.line == cur_line
              var max_len = max([20, &columns - 15])
              var msg = substitute(d.message, "\n", " ", "g")
              if strchars(msg) > max_len
                msg = strcharpart(msg, 0, max_len - 3) .. "..."
              endif
              echohl WarningMsg
              echomsg msg
              echohl None
              return
            endif
          endfor
        enddef

        def s:LspJumpDiag(dir: number)
          var key = string(bufnr("%"))
          if !has_key(s:lsp.diags, key) || empty(s:lsp.diags[key])
            return
          endif
          var lines: list<number> = []
          for d in s:lsp.diags[key]
            add(lines, d.range.start.line + 1)
          endfor
          uniq(sort(lines, "n"))
          var cur = line(".")
          if dir > 0
            for l in lines
              if l > cur
                cursor(l, 1)
                return
              endif
            endfor
            cursor(lines[0], 1)
          else
            for l in reverse(copy(lines))
              if l < cur
                cursor(l, 1)
                return
              endif
            endfor
            cursor(lines[-1], 1)
          endif
        enddef

        def g:LspHover()
          var uri = s:BufUri(bufnr("%"))
          if !s:lsp.ready || empty(uri)
            return
          endif
          var char_col = strchars(strpart(getline("."), 0, col(".") - 1))
          s:LspRequest("textDocument/hover", {
            textDocument: {uri: uri},
            position: {line: line(".") - 1, character: char_col}
          }, bufnr("%"), {})
        enddef

        def g:LspDefinition()
          var uri = s:BufUri(bufnr("%"))
          if !s:lsp.ready || empty(uri)
            return
          endif
          var char_col = strchars(strpart(getline("."), 0, col(".") - 1))
          s:LspRequest("textDocument/definition", {
            textDocument: {uri: uri},
            position: {line: line(".") - 1, character: char_col}
          }, bufnr("%"), {})
        enddef

        def g:LspReferences()
          var uri = s:BufUri(bufnr("%"))
          if !s:lsp.ready || empty(uri)
            return
          endif
          var char_col = strchars(strpart(getline("."), 0, col(".") - 1))
          s:LspRequest("textDocument/references", {
            textDocument: {uri: uri},
            position: {line: line(".") - 1, character: char_col},
            context: {includeDeclaration: true}
          }, bufnr("%"), {})
        enddef

        def g:LspRename()
          var uri = s:BufUri(bufnr("%"))
          if !s:lsp.ready || empty(uri)
            return
          endif
          var new_name = input("Rename to: ", expand("<cword>"))
          if empty(new_name)
            return
          endif
          var char_col = strchars(strpart(getline("."), 0, col(".") - 1))
          s:LspRequest("textDocument/rename", {
            textDocument: {uri: uri},
            position: {line: line(".") - 1, character: char_col},
            newName: new_name
          }, bufnr("%"), {})
        enddef

        augroup NativeLspNixd
          autocmd!
          autocmd FileType nix call s:LspEnsureStarted()
          autocmd FileType nix setlocal signcolumn=yes
          autocmd FileType nix nnoremap <buffer> gd :call g:LspDefinition()<CR>
          autocmd FileType nix nnoremap <buffer> gr :call g:LspReferences()<CR>
          autocmd FileType nix nnoremap <buffer> K  :call g:LspHover()<CR>
          autocmd FileType nix nnoremap <buffer> <leader>rn :call g:LspRename()<CR>
          autocmd FileType nix nnoremap <buffer> [g :call <SID>LspJumpDiag(-1)<CR>
          autocmd FileType nix nnoremap <buffer> ]g :call <SID>LspJumpDiag(1)<CR>

          autocmd TextChanged,TextChangedI *.nix call s:LspOnTextChanged()
          autocmd TextChangedI *.nix call s:LspOnTextChangedI()
          autocmd CursorMoved *.nix call s:LspEchoCursorDiag()
          autocmd BufWritePost *.nix call s:LspNotify('textDocument/didSave', {'textDocument': {'uri': 'file://' .. expand('%:p')}})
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

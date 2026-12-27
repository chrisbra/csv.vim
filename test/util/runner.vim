" Minimal test runner, sourced by test/test_*.vim. See test/README.md
"
" - Test_*()     must pass
" - KnownBug_*() documents behaviour that is currently broken. It must fail;
"                once it passes, the runner asks to rename it to Test_*().
set nocompatible
set encoding=utf-8
scriptencoding utf-8
set nomore noswapfile hidden viminfo=
let &runtimepath = getcwd() . ',' . &runtimepath
filetype plugin on
syntax on

let g:test_data = [
    \ 'name,qty,price',
    \ 'apple,3,1.50',
    \ 'pear,10,2.25',
    \ 'fig,7,0.75',
    \ 'apple,5,1.25']

" Open a fresh csv buffer. Optional argument: dict of buffer-local variables,
" that need to be set before the filetype plugin is loaded.
func! Csv(lines, ...)
    enew!
    for [key, val] in items(a:0 ? a:1 : {})
        call setbufvar('', key, val)
    endfor
    call setline(1, a:lines)
    call cursor(1, 1)
    setfiletype csv
endfunc

func! Buf()
    return getline(1, '$')
endfunc

" Return the output of a command, without the leading newline
func! Out(cmd)
    return substitute(execute(a:cmd), '^\n', '', '')
endfunc

" Return the messages of a command. Needed, when the command uses :redir (e.g.
" when loading the plugin), which is not possible inside execute().
" Do not use :silent here, it prevents adding messages to the history.
func! Messages(cmd)
    messages clear
    exe a:cmd
    return execute('messages')
endfunc

" Type keys with mappings applied
func! Keys(keys)
    call feedkeys(a:keys, 'xt')
endfunc

func! Visible()
    return filter(range(1, line('$')), 'foldclosed(v:val) == -1')
endfunc

func! AssertNear(expected, actual)
    call assert_true(abs(a:expected - a:actual) < 0.0001,
        \ printf('expected %s but got %s', string(a:expected), string(a:actual)))
endfunc

func! s:Reset()
    silent! only!
    enew!
    let cur = bufnr('')
    for buf in range(1, bufnr('$'))
        if buf != cur && bufexists(buf)
            exe 'silent! bwipe!' buf
        endif
    endfor
    for var in keys(g:)
        if var =~# '^csv_' || var =~# '^no_\(csv\|plugin\)_maps$'
            unlet g:[var]
        endif
    endfor
    let @/ = ''
    let @" = ''
    set selection=inclusive nogdefault
    " window-local options are kept when changing the buffer
    setlocal foldtext< fillchars< foldenable< foldmethod< foldlevel<
    setlocal foldcolumn< foldminlines< foldexpr< wrap< conceallevel<
    setlocal concealcursor< scrollbind< cursorbind< colorcolumn<
    call clearmatches()
    let v:errors = []
endfunc

func! s:Functions(prefix)
    let lines = split(execute('function /^' . a:prefix), "\n")
    return sort(map(lines, 'matchstr(v:val, ''^function \zs\w\+'')'))
endfunc

" In silent mode (-es) Vim exits with status 0, when it tries to read from a
" closed stdin. Make sure, this is not mistaken for success.
func! s:CheckFinished()
    if !s:finished
        call writefile([s:current . ': Vim exited while running this test'],
            \ 'test/errors.log')
        cquit
    endif
endfunc
let s:finished = 0
let s:current = ''
augroup TestRunner
    au!
    au VimLeavePre * call s:CheckFinished()
augroup END

" Run a single test and return the list of errors
func! s:Run(name)
    let s:current = a:name
    call s:Reset()
    try
        exe 'call' a:name . '()'
    catch
        call add(v:errors, v:throwpoint . ': ' . v:exception)
    endtry
    return copy(v:errors)
endfunc

func! RunTests()
    let failures = []
    let tests = s:Functions('Test_')
    let bugs = s:Functions('KnownBug_')
    for name in tests
        for error in s:Run(name)
            call add(failures, name . ': ' . error)
        endfor
    endfor
    for name in bugs
        if empty(s:Run(name))
            call add(failures, name . ': passes now, rename it to Test_*')
        endif
    endfor
    let s:finished = 1
    if empty(tests + bugs)
        call add(failures, 'no tests found')
    endif
    " 'verbose' is needed to get output in silent mode (-es)
    exe '1verbose echo' string(printf("  %d tests, %d known bugs, %d errors\n",
        \ len(tests), len(bugs), len(failures)))
    if !empty(failures)
        call writefile(failures, 'test/errors.log')
        cquit
    endif
    qa!
endfunc

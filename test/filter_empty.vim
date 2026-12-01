" Run from the project root: vim -Nu NONE -n -es -S test/filter_empty.vim
set nocompatible
set runtimepath^=.
filetype plugin on
new
call setline(1, ['first,middle,last', 'a,,c', ',x,d', 'b,y,e', ',z,f', 'q,,r'])
setfiletype csv

function! s:visible()
    return filter(range(1, line('$')), 'foldclosed(v:val) == -1')
endfunction

call cursor(2, 3)
execute "normal \<CR>"
call assert_equal([1, 2, 6], s:visible())
execute "normal \<BS>"
call cursor(3, 1)
call feedkeys(' ', 'xt')
call assert_equal([1, 2, 4, 6], s:visible())
execute "normal \<BS>"

let g:csv_move_folds = 1
call cursor(2, 3)
execute "normal \<CR>"
call assert_equal(['first,middle,last', 'a,,c', 'q,,r'], getline(1, 3))

execute "normal \<BS>"
let g:csv_move_folds = 0
%ArrangeColumn
call cursor(2, match(getline(2), ',') + 2)
execute "normal \<CR>"
call assert_equal([1, 2, 3], s:visible())

if !empty(v:errors)
    for err in v:errors
        echomsg err
    endfor
    cquit
endif
qa!

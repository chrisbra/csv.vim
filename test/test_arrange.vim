" :ArrangeColumn, :UnArrangeColumn and the related autocommands
source test/util/runner.vim
scriptencoding utf-8

let s:data = ['a,bbb,c,', '1,2,333,', '22,4,5,']

func Test_ArrangeColumn_right_aligned()
    call Csv(s:data)
    %ArrangeColumn
    call assert_equal([
        \ ' a,bbb,  c,',
        \ ' 1,  2,333,',
        \ '22,  4,  5,'], Buf())
endfunc

func Test_ArrangeColumn_defaults_to_current_line()
    call Csv(s:data)
    call cursor(2, 1)
    ArrangeColumn
    call assert_equal(['a,bbb,c,', ' 1,  2,333,', '22,4,5,'], Buf())
endfunc

func Test_ArrangeColumn_left_aligned()
    call Csv(s:data)
    let g:csv_arrange_align = 'l*'
    %ArrangeColumn
    call assert_equal([
        \ 'a ,bbb,c  ,',
        \ '1 ,2  ,333,',
        \ '22,4  ,5  ,'], Buf())
endfunc

func Test_ArrangeColumn_mixed_alignment()
    call Csv(s:data)
    let g:csv_arrange_align = 'lr'
    %ArrangeColumn
    call assert_equal([
        \ 'a ,bbb,  c,',
        \ '1 ,  2,333,',
        \ '22,  4,  5,'], Buf())
endfunc

func Test_ArrangeColumn_center()
    call Csv(['aaaaa,b,', 'x,y,'])
    let g:csv_arrange_align = 'c*'
    %ArrangeColumn
    call assert_equal([' aaaaa, b,', '   x  , y,'], Buf())
endfunc

func Test_ArrangeColumn_buffer_local_align()
    call Csv(s:data)
    let b:csv_arrange_align = 'l*'
    %ArrangeColumn
    call assert_equal('a ,bbb,c  ,', getline(1))
endfunc

func Test_ArrangeColumn_buffer_local_align_wins()
    call Csv(s:data)
    let g:csv_arrange_align = 'r*'
    let b:csv_arrange_align = 'l*'
    %ArrangeColumn
    call assert_equal('a ,bbb,c  ,', getline(1))
endfunc

func Test_ArrangeColumn_decimal()
    call Csv(['n,v,', 'a,1.5,', 'b,10.25,', 'c,3,'])
    let g:csv_arrange_align = 'l.'
    %ArrangeColumn
    " decimal separators are aligned
    let cols = map(getline(2, 4), 'stridx(v:val, ".")')
    call assert_equal([cols[0]], uniq(copy(cols)))
    call assert_notequal(-1, cols[0])
endfunc

func Test_ArrangeColumn_wide_chars()
    call Csv(['a,b,', '日本,x,', 'ä,y,'])
    %ArrangeColumn
    call assert_equal(['   a,b,', '日本,x,', '   ä,y,'], Buf())
endfunc

func Test_ArrangeColumn_bang_recalculates()
    call Csv(s:data)
    %ArrangeColumn
    call setline(2, 'long,2,3,')
    %ArrangeColumn!
    call assert_equal([
        \ '   a,bbb,c,',
        \ 'long,  2,3,',
        \ '  22,  4,5,'], Buf())
endfunc

func Test_ArrangeColumn_quoted_fields()
    call Csv(['a,b,', '"x,y",z,'])
    %ArrangeColumn
    call assert_equal(['    a,b,', '"x,y",z,'], Buf())
endfunc

func Test_ArrangeColumn_skipfirst()
    let g:csv_skipfirst = 1
    call Csv(['a,b,', 'xx,yy,', 'x,y,'])
    " the header width is always taken into account
    %ArrangeColumn!
    call assert_equal([' a, b,', 'xx,yy,', ' x, y,'], Buf())
endfunc

func Test_ArrangeColumn_empty_column_keeps_header_width()
    call Csv(['aaa,b,', ',1,', ',2,'])
    %ArrangeColumn
    call assert_equal(['aaa,b,', '   ,1,', '   ,2,'], Buf())
endfunc

func Test_ArrangeColumn_readonly_and_view()
    call Csv(s:data)
    setlocal readonly
    call cursor(3, 1)
    let stl = &stl
    %ArrangeColumn
    call assert_equal(' a,bbb,  c,', getline(1))
    call assert_true(&l:readonly)
    call assert_equal(3, line('.'))
    call assert_equal(stl, &stl)
endfunc

func Test_ArrangeColumn_tab_uses_vartabs()
    if !has('vartabs')
        return
    endif
    call Csv(["a\tb\tc", "111\t2\t3"])
    %ArrangeColumn
    call assert_equal(["a\tb\tc", "111\t2\t3"], Buf())
    call assert_notequal('', &l:vartabstop)
endfunc

func Test_UnArrangeColumn()
    call Csv(s:data)
    %ArrangeColumn
    %UnArrangeColumn
    call assert_equal(s:data, Buf())
endfunc

func Test_UnArrangeColumn_left_aligned()
    call Csv(s:data)
    let g:csv_arrange_align = 'l*'
    %ArrangeColumn
    %UnArrangeColumn
    call assert_equal(s:data, Buf())
endfunc

func Test_UnArrangeColumn_current_line()
    call Csv(s:data)
    %ArrangeColumn
    call cursor(2, 1)
    UnArrangeColumn
    call assert_equal([' a,bbb,  c,', '1,2,333,', '22,  4,  5,'], Buf())
endfunc

func Test_gdefault()
    set gdefault
    call Csv(s:data)
    %ArrangeColumn
    call assert_equal([' a,bbb,  c,', ' 1,  2,333,', '22,  4,  5,'], Buf())
    %UnArrangeColumn
    call assert_equal(s:data, Buf())
endfunc

func s:WithFile(lines, func)
    let file = tempname() . '.csv'
    call writefile(a:lines, file)
    try
        call call(a:func, [file])
    finally
        enew!
        call delete(file)
    endtry
endfunc

func s:CheckAutocmd(file)
    let g:csv_autocmd_arrange = 1
    exe 'edit' fnameescape(a:file)
    call assert_equal(' 1,  2,333,', getline(2))
    call setline(3, '99,  4,  5,')
    silent write
    " file is written unarranged, buffer is arranged again
    call assert_equal(['a,bbb,c,', '1,2,333,', '99,4,5,'], readfile(a:file))
    call assert_equal('99,  4,  5,', getline(3))
endfunc

func Test_autocmd_arrange()
    runtime plugin/csv.vim
    call s:WithFile(s:data, 's:CheckAutocmd')
endfunc

func s:CheckAutocmdOff(file)
    exe 'edit' fnameescape(a:file)
    call assert_equal(s:data, Buf())
endfunc

func Test_autocmd_arrange_is_off_by_default()
    runtime plugin/csv.vim
    call s:WithFile(s:data, 's:CheckAutocmdOff')
endfunc

func s:CheckAutocmdSize(file)
    let g:csv_autocmd_arrange = 1
    let g:csv_autocmd_arrange_size = 5
    exe 'edit' fnameescape(a:file)
    call assert_equal(s:data, Buf())
endfunc

func Test_autocmd_arrange_size()
    runtime plugin/csv.vim
    call s:WithFile(s:data, 's:CheckAutocmdSize')
endfunc

func Test_ArrangeColumn_left_aligned_without_trailing_delimiter()
    let g:csv_arrange_align = 'l*'
    call Csv(['a,bb', '111,2'])
    %ArrangeColumn
    call assert_equal(['a  ,bb', '111,2 '], Buf())
endfunc

call RunTests()

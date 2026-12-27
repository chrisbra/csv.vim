" Normal mode mappings and text objects
source test/util/runner.vim

func s:Pos()
    return [line('.'), col('.')]
endfunc

func s:Data()
    call Csv(['aaa,bbb,ccc', 'ddd,eee,fff', 'ggg,hhh,iii'])
endfunc

func Test_forward()
    for key in ['W', 'L', "\<C-Right>"]
        call s:Data()
        call Keys(key)
        call assert_equal([1, 5], s:Pos(), key)
        call Keys(key)
        call assert_equal([1, 9], s:Pos(), key)
        " continues in the next line
        call Keys(key)
        call assert_equal([2, 1], s:Pos(), key)
    endfor
endfunc

func Test_forward_count()
    call s:Data()
    call Keys('2W')
    call assert_equal([1, 9], s:Pos())
endfunc

func Test_backward()
    for key in ['E', "\<C-Left>"]
        call s:Data()
        call cursor(1, 9)
        " stops at the end (delimiter) of the previous fields
        call Keys(key)
        call assert_equal([1, 8], s:Pos(), key)
        call Keys(key)
        call assert_equal([1, 4], s:Pos(), key)
        call Keys(key)
        call assert_equal([1, 1], s:Pos(), key)
        call Keys(key)
        call assert_equal([1, 1], s:Pos(), key)
    endfor
endfunc

func Test_backward_count()
    call s:Data()
    call cursor(1, 9)
    call Keys('2E')
    call assert_equal([1, 4], s:Pos())
endfunc

func Test_H_stops_at_content()
    " example from :h csv-mapping-H
    call Csv(['aaa,   bbbb,ccc', 'aaa,   bbbb,ccc'])
    call cursor(1, 13)
    call Keys('H')
    call assert_equal([1, 8], s:Pos())
    call Keys('H')
    call assert_equal([1, 5], s:Pos())
    call Keys('H')
    call assert_equal([1, 1], s:Pos())
endfunc

func Test_up_down()
    for [down, up] in [['J', 'K'], ["\<Down>", "\<Up>"]]
        call s:Data()
        call cursor(1, 6)
        call Keys(down)
        call assert_equal([2, 6], s:Pos())
        call Keys(down)
        call assert_equal([3, 6], s:Pos())
        " stays in the last line
        call Keys(down)
        call assert_equal([3, 6], s:Pos())
        call Keys('2' . up)
        call assert_equal([1, 6], s:Pos())
    endfor
endfunc

func Test_up_down_stays_in_column()
    call Csv(['a,b,c', 'long,longer,x', 'a,b,c'])
    call cursor(1, 3)
    call Keys('J')
    call assert_equal([2, 2], [line('.'), csv#WColumn()])
    call Keys('J')
    call assert_equal([3, 2], [line('.'), csv#WColumn()])
endfunc

func Test_down_skips_closed_folds()
    call Csv(['h,x', 'a,1', 'b,2', 'a,3'])
    call cursor(2, 1)
    call Keys("\<CR>")
    call Keys('J')
    call assert_equal(4, line('.'))
endfunc

func Test_localleader_keeps_original_commands()
    call s:Data()
    call Keys('\J')
    call assert_equal('aaa,bbb,ccc ddd,eee,fff', getline(1))
endfunc

func Test_inner_field()
    call s:Data()
    call cursor(1, 5)
    call Keys('yif')
    call assert_equal('bbb', @")
    call cursor(1, 1)
    call Keys('yif')
    call assert_equal('aaa', @")
    call cursor(1, 9)
    call Keys('yif')
    call assert_equal('ccc', @")
endfunc

func Test_outer_field()
    call s:Data()
    call cursor(1, 5)
    call Keys('yaf')
    call assert_equal('bbb,', @")
    call cursor(2, 1)
    call Keys('yaf')
    call assert_equal('ddd,', @")
endfunc

func Test_field_from_the_middle()
    call s:Data()
    call cursor(1, 6)
    call Keys('yif')
    call assert_equal('bbb', @")
endfunc

func Test_field_selection_exclusive()
    set selection=exclusive
    call s:Data()
    call cursor(1, 5)
    call Keys('yif')
    call assert_equal('bbb', @")
endfunc

func Test_field_delete_and_change()
    call s:Data()
    call cursor(1, 5)
    call Keys('daf')
    call assert_equal('aaa,ccc', getline(1))
    call cursor(2, 5)
    call Keys("cifxx\<Esc>")
    call assert_equal('ddd,xx,fff', getline(2))
endfunc

func Test_same_field_region()
    call Csv(['h,x', 'a,1', 'b,1', 'c,1', 'd,2'])
    call cursor(3, 3)
    call Keys('yiL')
    call assert_equal(['a,1', 'b,1', 'c,1'], getreg('"', 1, 1))
    call assert_equal('V', getregtype('"'))
endfunc

func Test_insert_cr_adds_line()
    call Csv(['a,b', '1,2'])
    call cursor(1, 3)
    call Keys("a\<CR>x\<Esc>")
    call assert_equal(['a,b', 'x', '1,2'], Buf())
endfunc

func Test_replace_cr_moves_down()
    " :h csv-mapping: does not create a new row in Replace mode
    call Csv(['aaa,bbb', 'ccc,ddd', 'eee,fff'])
    call cursor(1, 5)
    call Keys("RX\<CR>Y\<Esc>")
    call assert_equal(['aaa,Xbb', 'ccc,Ydd', 'eee,fff'], Buf())
endfunc

func Test_H()
    call s:Data()
    call cursor(1, 10)
    call Keys('H')
    call assert_equal([1, 5], s:Pos())
    call Keys('H')
    call assert_equal([1, 1], s:Pos())
    call Keys('H')
    call assert_equal([1, 1], s:Pos())
    call cursor(1, 9)
    call Keys('2H')
    call assert_equal([1, 1], s:Pos())
endfunc

func Test_field_any_cursor_position()
    call Csv(['aaa,,ccc,ddd', '1,2,3,4'])
    for [col, field] in [[2, 'aaa'], [4, 'aaa'], [7, 'ccc'], [8, 'ccc'], [9, 'ccc'], [11, 'ddd']]
        call cursor(1, col)
        call Keys('yif')
        call assert_equal(field, @", col)
    endfor
endfunc

call RunTests()

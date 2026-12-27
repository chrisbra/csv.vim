" Fixed width columns
source test/util/runner.vim

func s:Fixed()
    " columns: 1-4, 5-7, 8-
    call Csv(['nameqtyprice', 'pear 10 2.25', 'fig   7 0.75'],
        \ {'csv_fixed_width': '1,5,8'})
endfunc

func Test_setup()
    call s:Fixed()
    call assert_equal([1, 5, 8], b:csv_fixed_width_cols)
    call assert_equal(3, csv#MaxColumns())
endfunc

func Test_invalid_definition()
    let msg = Messages('call Csv(["abc"], {"csv_fixed_width": "1;5"})')
    call assert_match('Please specify the list of character columns', msg)
endfunc

func Test_WhatColumn()
    call s:Fixed()
    let cols = []
    for col in [1, 4, 5, 7, 8, 12]
        call cursor(2, col)
        call add(cols, csv#WColumn())
    endfor
    call assert_equal([1, 1, 2, 2, 3, 3], cols)
endfunc

func Test_CSVWidth()
    call s:Fixed()
    call assert_equal([4, 3, 5], CSVWidth())
endfunc

func Test_unsupported_commands()
    call s:Fixed()
    let lines = Buf()
    for cmd in ['ArrangeColumn', 'UnArrangeColumn', 'HeaderToggle', 'VHeaderToggle',
        \ 'NewDelimiter ;', 'DupColumn', 'AddColumn', 'Transpose']
        call assert_match('CSV: .*\(fixed.width\|only works for delimited\)',
            \ Out(cmd), cmd)
        call assert_equal(lines, Buf(), cmd)
        call assert_equal(1, winnr('$'), cmd)
    endfor
endfunc

func Test_DeleteColumn()
    call s:Fixed()
    DeleteColumn 1
    call assert_equal(['qtyprice', ' 10 2.25', '  7 0.75'], Buf())
    call s:Fixed()
    DeleteColumn 2
    call assert_equal(['nameprice', 'pear 2.25', 'fig  0.75'], Buf())
endfunc

func Test_Sort()
    call s:Fixed()
    Sort 2n
    call assert_equal(['nameqtyprice', 'fig   7 0.75', 'pear 10 2.25'], Buf())
endfunc

func Test_filter()
    call Csv(['nameqtyprice', 'pear 10 2.25', 'fig   7 0.75', 'pear  3 1.00'],
        \ {'csv_fixed_width': '1,5,8'})
    call cursor(2, 1)
    call Keys("\<CR>")
    call assert_equal([1, 2, 4], Visible())
endfunc

func Test_SumCol()
    call s:Fixed()
    call assert_equal('17.0', Out('SumCol 2'))
endfunc

func Test_CSVFixed_wizard()
    call Csv(['nameqtyprice', 'pear 10 2.25'])
    " mark column 5 with space, finish on column 8
    call feedkeys(":CSVFixed\<CR>" . repeat("\<Right>", 4) . "\<Space>" .
        \ repeat("\<Right>", 3) . "\<CR>", 'xt')
    call assert_equal('1,5,8', b:csv_fixed_width)
    call assert_equal(3, csv#MaxColumns())
endfunc

func Test_CSVFixed_wizard_abort()
    call Csv(['nameqtyprice', 'pear 10 2.25'])
    call feedkeys(":CSVFixed\<CR>\<Right>\<Space>\<Esc>", 'xt')
    call assert_false(exists('b:csv_fixed_width'))
    call assert_equal('', &l:colorcolumn)
endfunc

func Test_Column()
    call s:Fixed()
    1Column! a
    call assert_equal(['pear', 'fig '], getreg('a', 1, 1))
endfunc

call RunTests()

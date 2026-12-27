" Commands that modify the buffer
source test/util/runner.vim

func s:Abc()
    call Csv(['a,b,c', '1,2,3', '4,5,6'])
endfunc

func Test_DeleteColumn()
    call s:Abc()
    DeleteColumn 1
    call assert_equal(['b,c', '2,3', '5,6'], Buf())
    call s:Abc()
    DeleteColumn 2
    call assert_equal(['a,c', '1,3', '4,6'], Buf())
endfunc

func Test_DeleteColumn_last()
    " The delimiter of the previous column is kept
    call s:Abc()
    DeleteColumn 3
    call assert_equal(['a,b,', '1,2,', '4,5,'], Buf())
endfunc

func Test_DeleteColumn_current()
    call s:Abc()
    call cursor(2, 3)
    let msg = Out('DeleteColumn')
    call assert_equal(['a,c', '1,3', '4,6'], Buf())
    call assert_match('1 column deleted', msg)
endfunc

func Test_DeleteColumn_range()
    call Csv(['a,b,c,d', '1,2,3,4'])
    let msg = Out('DeleteColumn 2-3')
    call assert_equal(['a,d', '1,4'], Buf())
    call assert_match('2 columns deleted', msg)
endfunc

func Test_DeleteColumn_pattern()
    call Csv(['foo1,b,foo2,d', '1,2,3,4'])
    DeleteColumn /foo
    call assert_equal(['b,d', '2,4'], Buf())
    call assert_match('no column deleted', Out('DeleteColumn /nomatch'))
endfunc

func Test_DeleteColumn_invalid()
    call s:Abc()
    silent DeleteColumn 5
    call assert_equal(['a,b,c', '1,2,3', '4,5,6'], Buf())
endfunc

func Test_DeleteColumn_readonly()
    call s:Abc()
    setlocal readonly
    DeleteColumn 1
    call assert_equal(['b,c', '2,3', '5,6'], Buf())
    call assert_true(&l:readonly)
endfunc

func Test_DeleteColumn_quoted()
    call Csv(['a,b,c', '1,"x,y",3'])
    DeleteColumn 2
    call assert_equal(['a,c', '1,3'], Buf())
endfunc

func Test_AddColumn()
    call s:Abc()
    call cursor(1, 1)
    AddColumn
    call assert_equal(['a, ,b,c', '1, ,2,3', '4, ,5,6'], Buf())
endfunc

func Test_AddColumn_positions()
    call s:Abc()
    AddColumn 2
    call assert_equal(['a,b, ,c', '1,2, ,3', '4,5, ,6'], Buf())
    call s:Abc()
    AddColumn 3
    call assert_equal(['a,b,c, ', '1,2,3, ', '4,5,6, '], Buf())
    call s:Abc()
    AddColumn $
    call assert_equal(['a,b,c, ', '1,2,3, ', '4,5,6, '], Buf())
endfunc

func Test_AddColumn_count_and_range()
    call s:Abc()
    2,3AddColumn 1 2
    call assert_equal(['a,b,c', '1, , ,2,3', '4, , ,5,6'], Buf())
endfunc

func Test_AddColumn_skips_comments()
    let g:csv_comment = '#'
    call Csv(['a,b', '#x,y', '1,2'])
    AddColumn 1
    call assert_equal(['a, ,b', '#x,y', '1, ,2'], Buf())
endfunc

func Test_DupColumn()
    call s:Abc()
    call cursor(2, 3)
    DupColumn
    call assert_equal(['a,b,b,c', '1,2,2,3', '4,5,5,6'], Buf())
endfunc

func Test_DupColumn_args()
    call s:Abc()
    2,3DupColumn 1 2
    call assert_equal(['a,b,c', '1,1,1,2,3', '4,4,4,5,6'], Buf())
endfunc

func Test_DupColumn_last()
    call s:Abc()
    DupColumn 3
    call assert_equal(['a,b,c,c', '1,2,3,3', '4,5,6,6'], Buf())
endfunc

func Test_MoveColumn()
    call s:Abc()
    MoveColumn 1 2
    call assert_equal(['b,a,c', '2,1,3', '5,4,6'], Buf())
endfunc

func Test_MoveColumn_to_end()
    call s:Abc()
    MoveColumn 1 3
    call assert_equal(['b,c,a', '2,3,1', '5,6,4'], Buf())
    call s:Abc()
    MoveColumn 1 $
    call assert_equal(['b,c,a', '2,3,1', '5,6,4'], Buf())
    call s:Abc()
    call cursor(2, 3)
    MoveColumn
    call assert_equal(['a,c,b', '1,3,2', '4,6,5'], Buf())
endfunc

func Test_MoveColumn_range()
    call s:Abc()
    2,$MoveColumn 1 2
    call assert_equal(['a,b,c', '2,1,3', '5,4,6'], Buf())
endfunc

func Test_MoveColumn_to_the_left_is_refused()
    call s:Abc()
    call assert_match('Destination column before source', Out('MoveColumn 3 1'))
    call assert_equal(['a,b,c', '1,2,3', '4,5,6'], Buf())
endfunc

func Test_MoveColumn_skips_comments()
    let g:csv_comment = '#'
    call Csv(['a,b', '#x,y', '1,2'])
    MoveColumn 1 2
    call assert_equal(['b,a', '#x,y', '2,1'], Buf())
endfunc

func Test_Sort()
    call Csv(g:test_data)
    Sort 1
    call assert_equal(['name,qty,price', 'apple,3,1.50', 'apple,5,1.25',
        \ 'fig,7,0.75', 'pear,10,2.25'], Buf())
    Sort! 1
    call assert_equal(['name', 'pear', 'fig', 'apple', 'apple'],
        \ map(Buf(), 'split(v:val, ",")[0]'))
endfunc

func s:Qty()
    return map(getline(2, '$'), 'split(v:val, ",")[1]')
endfunc

func Test_Sort_flags()
    call Csv(g:test_data)
    " lexical
    Sort 2
    call assert_equal(['10', '3', '5', '7'], s:Qty())
    " numeric
    Sort 2n
    call assert_equal(['3', '5', '7', '10'], s:Qty())
    Sort! 2n
    call assert_equal(['10', '7', '5', '3'], s:Qty())
    " float, by price
    Sort 3f
    call assert_equal(['7', '5', '3', '10'], s:Qty())
endfunc

func Test_Sort_hex()
    call Csv(['a,b', 'x,0x10', 'y,0x9', 'z,0xA'])
    Sort 2x
    call assert_equal(['a,b', 'y,0x9', 'z,0xA', 'x,0x10'], Buf())
endfunc

func Test_Sort_ignorecase()
    call Csv(['h,x', 'b,1', 'C,2', 'a,3'])
    Sort 1i
    call assert_equal(['h,x', 'a,3', 'b,1', 'C,2'], Buf())
endfunc

func Test_Sort_current_column()
    call Csv(['h,x', 'a,3', 'b,1', 'c,2'])
    call cursor(2, 3)
    Sort
    call assert_equal(['h,x', 'b,1', 'c,2', 'a,3'], Buf())
endfunc

func Test_Sort_range()
    call Csv(['h,x', 'c,1', 'b,2', 'a,3'])
    2,3Sort 1
    call assert_equal(['h,x', 'b,2', 'c,1', 'a,3'], Buf())
endfunc

func Test_Sort_without_headerline()
    call Csv(['c,1', 'b,2', 'a,3'], {'csv_headerline': 0})
    Sort 1
    call assert_equal(['a,3', 'b,2', 'c,1'], Buf())
endfunc

func Test_Sort_headerline_2()
    call Csv(['x,x', 'h,h', 'c,1', 'b,2', 'a,3'], {'csv_headerline': 2})
    2,$Sort 1
    call assert_equal(['x,x', 'h,h', 'a,3', 'b,2', 'c,1'], Buf())
endfunc

func Test_NewRecord()
    call s:Abc()
    call cursor(2, 1)
    NewRecord
    call assert_equal(4, line('$'))
    call assert_equal(['1,2,3', '4,5,6'], [getline(2), getline(4)])
    call assert_match('^\s*,\s*,\s*$', getline(3))
endfunc

func Test_NewRecord_count()
    call s:Abc()
    call cursor(3, 1)
    NewRecord 3
    call assert_equal(6, line('$'))
    call assert_equal(['4,5,6'], getline(3, 3))
endfunc

func Test_NewRecord_range()
    call s:Abc()
    2,3NewRecord 2
    call assert_equal('1,2,3', getline(2))
    call assert_equal('4,5,6', getline(5))
endfunc

func Test_NewRecord_invalid_count()
    call s:Abc()
    call assert_match('Invalid count', Out('NewRecord foo'))
endfunc

func Test_NewDelimiter()
    call Csv(['a,"b,x",c', '1,2,3'])
    NewDelimiter ;
    call assert_equal(['a;"b,x";c', '1;2;3'], Buf())
    call assert_equal(';', b:delimiter)
    call assert_equal(3, csv#MaxColumns())
    call assert_false(exists('g:csv_delim'))
endfunc

func Test_NewDelimiter_tab()
    call s:Abc()
    NewDelimiter \t
    call assert_equal(["a\tb\tc", "1\t2\t3", "4\t5\t6"], Buf())
    call assert_equal("\t", b:delimiter)
endfunc

func Test_NewDelimiter_strips_trailing_delimiter_and_skips_comments()
    let g:csv_comment = '#'
    call Csv(['a,b,', '#x,y', '1,2,'])
    NewDelimiter ;
    call assert_equal(['a;b', '#x,y', '1;2'], Buf())
endfunc

func Test_NewDelimiter_restores_g_csv_delim()
    let g:csv_delim = ','
    call s:Abc()
    NewDelimiter ;
    call assert_equal(',', g:csv_delim)
    call assert_equal(';', b:delimiter)
endfunc

func Test_NewDelimiter_readonly()
    call s:Abc()
    setlocal readonly nomodifiable
    NewDelimiter ;
    call assert_equal('a;b;c', getline(1))
    call assert_equal([1, 0], [&l:ro, &l:ma])
endfunc

func Test_Transpose()
    call Csv(['a,b,c', '1,2,3'])
    Transpose
    call assert_equal(['a,1', 'b,2', 'c,3'], Buf())
    Transpose
    call assert_equal(['a,b,c', '1,2,3'], Buf())
endfunc

func Test_Transpose_range()
    call Csv(['a,b', '1,2', '3,4'])
    2,3Transpose
    call assert_equal(['a,b', '1,3', '2,4'], Buf())
endfunc

func Test_Transpose_deletes_comments()
    let g:csv_comment = '#'
    call Csv(['a,b', '#x,y', '1,2'])
    Transpose
    call assert_equal(['a,1', 'b,2'], Buf())
endfunc

func Test_Transpose_keeps_trailing_delimiter()
    call Csv(['a,b,', '1,2,'])
    Transpose
    call assert_equal(['a,1,', 'b,2,'], Buf())
endfunc

func Test_Substitute_column()
    call Csv(['x,x,x', 'x,x,x'])
    Substitute 2/x/y/
    call assert_equal(['x,y,x', 'x,y,x'], Buf())
endfunc

func Test_Substitute_current_column()
    call Csv(['x,x,x', 'x,x,x'])
    call cursor(1, 5)
    Substitute /x/y/
    call assert_equal(['x,x,y', 'x,x,y'], Buf())
endfunc

func Test_Substitute_column_range()
    call Csv(['x,x,x,x', 'x,x,x,x'])
    Substitute 2,3/x/y/
    call assert_equal(['x,y,y,x', 'x,y,y,x'], Buf())
endfunc

func Test_Substitute_all_columns()
    call Csv(['x,x,x', 'x,x,x'])
    Substitute 1,$/x/y/g
    call assert_equal(['y,y,y', 'y,y,y'], Buf())
endfunc

func Test_Substitute_line_range()
    call Csv(['x,x', 'x,x', 'x,x'])
    2,3Substitute 1/x/y/
    call assert_equal(['x,x', 'y,x', 'y,x'], Buf())
endfunc

func Test_Substitute_keeps_cursor_and_search()
    call Csv(['x,x', 'x,x'])
    call cursor(2, 3)
    let @/ = 'keepme'
    Substitute 1/x/y/
    call assert_equal([2, 3], [line('.'), col('.')])
    call assert_equal('keepme', @/)
endfunc

func s:Convert(cmd)
    call feedkeys(':' . a:cmd . "\<CR>\<CR>\<CR>\<CR>", 'xt')
endfunc

func Test_ConvertData()
    let g:csv_pre_convert = '<table>'
    let g:csv_post_convert = '</table>'
    let g:csv_convert = '<td>%s</td><td>%s</td>'
    call Csv(['a,b', '1,2'])
    call s:Convert('ConvertData!')
    call assert_equal(['<table>', '<td>a</td><td>b</td>',
        \ '<td>1</td><td>2</td>', '</table>'], Buf())
    call assert_equal(2, winnr('$'))
endfunc

func Test_ConvertData_keeps_delimiter_without_bang()
    let g:csv_convert = '(%s)(%s)'
    call Csv(['a,b', '1,2'])
    call s:Convert('2ConvertData')
    call assert_equal(['(1,)(2)'], Buf())
endfunc

func Test_ConvertData_without_placeholder()
    let g:csv_convert = 'foo'
    call Csv(['a,b', '1,2'])
    call assert_match('No Columns defined',
        \ Out('call csv#DoForEachColumn(1, 2, 0)'))
    call assert_equal(1, winnr('$'))
endfunc

func Test_ConvertData_undefined()
    call s:Abc()
    call assert_match('need to define how to convert',
        \ Out('call csv#DoForEachColumn(1, 2, 0)'))
endfunc

func Test_ConvertData_special_chars()
    let g:csv_convert = '[%s][%s]'
    call Csv(['a&b,c', '1,2'])
    call csv#DoForEachColumn(1, 1, 1)
    call assert_equal(['[a&b][c]'], Buf())
endfunc

func Test_ConvertData_placeholder_count()
    " value containing %s, and more placeholders than columns
    let g:csv_convert = '%s-%s-%s'
    call Csv(['%s,b', '1,2'])
    call csv#DoForEachColumn(1, 1, 1)
    call assert_equal(['%s-b-%s'], Buf())
endfunc

func Test_DupColumn_last_with_trailing_delimiter()
    call Csv(['a,b,', '1,2,'])
    DupColumn 2 2
    call assert_equal(['a,b,b,b,', '1,2,2,2,'], Buf())
endfunc

func Test_Sort_only_header()
    call s:Abc()
    1Sort! 1
    call assert_equal(['a,b,c', '1,2,3', '4,5,6'], Buf())
endfunc

call RunTests()

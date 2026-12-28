" Querying columns: :WhatColumn, :NrColumns, :SearchInColumn, :HiColumn,
" :Column, :ColumnWidth, :Analyze, :Duplicates and the public functions
source test/util/runner.vim
scriptencoding utf-8

func Test_WhatColumn()
    call Csv(g:test_data)
    call cursor(2, 1)
    call assert_equal('1', Out('WhatColumn'))
    call cursor(2, 7)
    call assert_equal('2', Out('WhatColumn'))
    call cursor(2, 12)
    call assert_equal('3', Out('WhatColumn'))
endfunc

func Test_WhatColumn_on_delimiter_belongs_to_left_field()
    call Csv(g:test_data)
    call cursor(2, 6)
    call assert_equal('1', Out('WhatColumn'))
endfunc

func Test_WhatColumn_bang_returns_name()
    call Csv(g:test_data)
    call cursor(2, 7)
    call assert_equal('qty', Out('WhatColumn!'))
endfunc

func Test_WhatColumn_bang_uses_headerline()
    call Csv(['x,y', 'name,qty', 'a,1'], {'csv_headerline': 2})
    call cursor(3, 3)
    call assert_equal('qty', Out('WhatColumn!'))
endfunc

func Test_WhatColumn_bang_missing_header_field()
    call Csv(['a,b', '1,2,3'])
    call cursor(2, 5)
    call assert_match('Header has no field 3', Out('WhatColumn!'))
endfunc

func Test_WhatColumn_empty_fields()
    call Csv(['a,b,c,d', ',,,x'])
    call assert_equal([1, 2, 3, 4],
        \ map(range(1, 4), '[cursor(2, v:val), csv#WColumn()][1]'))
endfunc

func Test_WhatColumn_multibyte()
    call Csv(['ä,ö,ü', 'über,größe,x'])
    call cursor(2, match(getline(2), 'x') + 1)
    call assert_equal(3, csv#WColumn())
    call assert_equal('ü', csv#WColumn(1))
endfunc

func Test_NrColumns()
    call Csv(['a,b', '1,2,3', '1'])
    call assert_equal('3', Out('NrColumns'))
    call cursor(1, 1)
    call assert_equal('2', Out('NrColumns!'))
    call cursor(3, 1)
    call assert_equal('1', Out('NrColumns!'))
endfunc

func Test_NrColumns_skips_comments()
    let g:csv_comment = '#'
    call Csv(['a,b', '#1,2,3,4,5', '1,2'])
    call assert_equal('2', Out('NrColumns'))
endfunc

func Test_trailing_delimiter_adds_no_column()
    call Csv(['a,b,', '1,2,'])
    call assert_equal(2, csv#MaxColumns())
endfunc

func Test_NrColumns_bang_on_comment()
    let g:csv_comment = '#'
    call Csv(['a,b', '#x', '1,2'])
    call cursor(2, 1)
    call assert_match('No valid CSV Column', Out('NrColumns!'))
endfunc

func Test_SearchInColumn()
    call Csv(['a,b,c', 'x,1,x', '1,x,1', 'x,x,x'])
    SearchInColumn 2 /x/
    call assert_equal([3, 3], [line('.'), col('.')])
    normal! n
    call assert_equal([4, 3], [line('.'), col('.')])
endfunc

func Test_SearchInColumn_first_and_last()
    call Csv(['a,b,c', 'x,2,y', '1,x,x'])
    SearchInColumn 1 /1/
    call assert_equal([3, 1], [line('.'), col('.')])
    call cursor(1, 1)
    SearchInColumn 3 /x/
    call assert_equal([3, 5], [line('.'), col('.')])
endfunc

func Test_SearchInColumn_first_matches_next_column()
    call Csv(['a,b,c', 'x,1,y', '1,x,x'])
    SearchInColumn 1 /1/
    call assert_equal([3, 1], [line('.'), col('.')])
endfunc

func Test_SearchInColumn_current_column_and_other_separator()
    call Csv(['a,b,c', 'x/,1,x', '1,x/,1'])
    call cursor(1, 3)
    SearchInColumn #x/#
    call assert_equal([3, 3], [line('.'), col('.')])
endfunc

func Test_SearchInColumn_errors()
    call Csv(g:test_data)
    call assert_match('Usage', Out('SearchInColumn foo'))
    call assert_match('no column 9', Out('SearchInColumn 9 /foo/'))
    call assert_match('E486: Pattern not found in column 2',
        \ Out('SearchInColumn 2 /apple/'))
endfunc

func Test_HiColumn()
    call Csv(g:test_data)
    HiColumn 2
    let matches = getmatches()
    call assert_equal(1, len(matches))
    call assert_equal('WildMenu', matches[0].group)
    call assert_equal('3,', matchstr(getline(2), matches[0].pattern))
    HiColumn 1
    call assert_equal(1, len(getmatches()))
    call assert_equal('apple,', matchstr(getline(2), getmatches()[0].pattern))
    HiColumn!
    call assert_equal([], getmatches())
endfunc

func Test_HiColumn_current_column()
    call Csv(g:test_data)
    call cursor(2, 9)
    HiColumn
    call assert_equal('1.50', matchstr(getline(2), getmatches()[0].pattern))
endfunc

func Test_HiColumn_invalid()
    call Csv(g:test_data)
    call assert_match('no column 4', Out('HiColumn 4'))
    call assert_equal([], getmatches())
endfunc

func Test_HiColumn_group()
    let g:csv_hiGroup = 'IncSearch'
    call Csv(g:test_data)
    HiColumn 1
    call assert_equal('IncSearch', getmatches()[0].group)
endfunc

func Test_highlight_column_follows_cursor()
    let g:csv_highlight_column = 'y'
    call Csv(g:test_data)
    call cursor(2, 7)
    doautocmd CursorMoved
    call assert_equal('3,', matchstr(getline(2), getmatches()[0].pattern))
    call cursor(2, 1)
    doautocmd CursorMoved
    call assert_equal('apple,', matchstr(getline(2), getmatches()[0].pattern))
endfunc

func Test_highlight_column_preserves_block_append()
    let g:csv_highlight_column = 'y'
    let g:no_csv_maps = 1
    call Csv(['abc,1', 'defghi,2', 'j,3'])
    call Keys("gg0\<C-v>G$")
    doautocmd CursorMoved
    call Keys("A,xyz\<Esc>")
    call assert_equal(['abc,1,xyz', 'defghi,2,xyz', 'j,3,xyz'], Buf())
endfunc

func Test_Column()
    call Csv(g:test_data)
    call cursor(1, 1)
    Column
    call assert_equal(['name,', 'apple,', 'pear,', 'fig,', 'apple,'],
        \ getreg('"', 1, 1))
    call assert_equal("\<C-V>", getregtype('"')[0])
endfunc

func Test_Column_count_register_and_bang()
    call Csv(g:test_data)
    2Column a
    call assert_equal(['qty,', '3,', '10,', '7,', '5,'], getreg('a', 1, 1))
    3Column! b
    call assert_equal(['1.50', '2.25', '0.75', '1.25'], getreg('b', 1, 1))
endfunc

func Test_Column_skips_comments()
    let g:csv_comment = '#'
    call Csv(['a,b', '#x,y', '1,2'])
    2Column a
    call assert_equal(['b', '2'], getreg('a', 1, 1))
endfunc

func Test_Column_skips_folded_lines()
    call Csv(g:test_data)
    call cursor(2, 1)
    call Keys("\<CR>")
    2Column a
    call assert_equal(['qty,', '3,', '5,'], getreg('a', 1, 1))
endfunc

func Test_ColumnWidth()
    call Csv(g:test_data)
    let out = Out('ColumnWidth')
    call assert_match('Column 01: 5', out)
    call assert_match('Column 02: 3', out)
    " Last column has no trailing delimiter, widths are always reduced by one
    call assert_match('Column 03:', out)
endfunc

func Test_ColumnWidth_last_column()
    call Csv(g:test_data)
    call assert_equal([5, 3, 5], CSVWidth())
endfunc

func Test_CSVWidth()
    call Csv(['a,bb,c,', '1,2,333,'])
    call assert_equal([1, 2, 3], CSVWidth())
endfunc

func Test_CSVWidth_uses_display_width()
    call Csv(['a,b,', '日本,x,'])
    call assert_equal([4, 1], CSVWidth())
endfunc

func Test_CSVField()
    call Csv(['a, b ,c', '1,  2 ,3'])
    call assert_equal('1', CSVField(1, 2))
    call assert_equal('2', CSVField(2, 2))
    call assert_equal('3', CSVField(3, 2))
    call assert_equal('  2 ,', CSVField(2, 2, 1))
    " columns are clamped
    call assert_equal('3', CSVField(9, 2))
endfunc

func Test_functions_outside_of_csv_buffers()
    call Csv(g:test_data)
    new
    call assert_equal('', CSVPat(1))
    call assert_match('no CSV file', Out('call CSVSum(1, "", 1, 1)'))
endfunc

func Test_CSVCol()
    call Csv(g:test_data)
    call cursor(3, 6)
    call assert_equal(2, CSVCol())
    call assert_equal('qty', CSVCol(1))
endfunc

func Test_CSV_WCol()
    call Csv(g:test_data)
    call cursor(3, 6)
    call assert_equal(' 2/3', CSV_WCol())
    call assert_equal('qty', CSV_WCol('Name'))
    call assert_equal('qty', CSV_WCol(1))
endfunc

func Test_CSVPat()
    call Csv(['a,b,c', 'x,x,x', 'x,y,x'])
    for col in range(1, 3)
        let expected = (col - 1) * 2
        call assert_equal(expected, match('x,x,x', CSVPat(col, 'x')), col)
    endfor
    call assert_equal(-1, match('x,y,x', CSVPat(2, 'x')))
    call assert_equal('y', matchstr('x,y,x', CSVPat(2)))
endfunc

func Test_Analyze()
    call Csv(g:test_data)
    let lines = split(Out('Analyze 1'), "\n")
    call assert_match('^Nr\s\+Count\s\+%\s\+Value', lines[0])
    call assert_match('^01\s\+02\s\+50%\s\+apple$', lines[2])
    call assert_match('^02\s\+01\s\+25%', lines[3])
    call assert_match('^03\s\+01\s\+25%', lines[4])
    call assert_match('different values in column 1: 3', lines[-1])
endfunc

func Test_Analyze_top_n()
    call Csv(['h,x'] + map(['a', 'a', 'a', 'b', 'b', 'c'], 'v:val . ",1"'))
    let lines = split(Out('Analyze 1 2'), "\n")
    call assert_match('^01\s\+03\s\+50%\s\+a$', lines[2])
    call assert_match('^02\s\+02\s\+33%\s\+b$', lines[3])
    call assert_match('^=', lines[4])
    call assert_match('column 1: 3', lines[5])
endfunc

func Test_Analyze_counts_empty_values_as_null()
    call Csv(['a,b', ',1', ',2', 'x,3'])
    call assert_match('01\s\+02\s\+67%\s\+NULL', Out('Analyze 1'))
endfunc

func Test_Analyze_invalid_column()
    call Csv(g:test_data)
    call assert_match('no column 7', Out('Analyze 7'))
endfunc

func Test_Duplicates()
    call Csv(['a,b,c', '1,2,3', '1,5,3', '4,2,3'])
    call assert_match('Duplicate Row 3', Out('Duplicates 1'))
    call assert_match('Duplicate Row 4', Out('Duplicates 2'))
    call assert_match('Duplicate Row 3', Out('Duplicates 1,3'))
    call assert_notmatch('Duplicate Row 4', Out('Duplicates 1,3'))
    call assert_match('No Duplicate Row found', Out('Duplicates 1,2'))
    call assert_match('No Duplicate Row found', Out('Duplicates 1-3'))
endfunc

func Test_Duplicates_current_column()
    call Csv(['a,b', '1,2', '3,2'])
    call cursor(1, 1)
    call assert_match('No Duplicate Row found', Out('Duplicates'))
    call cursor(1, 3)
    call assert_match('Duplicate Row 3', Out('Duplicates'))
endfunc

func Test_Duplicates_reports_at_most_10()
    call Csv(['a,b'] + repeat(['1,2'], 15))
    let out = Out('Duplicates 1')
    call assert_equal(10, count(out, 'CSV: Duplicate Row'))
    call assert_match('More duplicate Rows after: 13', out)
endfunc

func Test_Duplicates_skips_comments()
    let g:csv_comment = '#'
    call Csv(['a,b', '#x,y', '1,2', '#x,y', '1,3'])
    let out = Out('Duplicates 1')
    call assert_match('Duplicate Row 5', out)
    call assert_equal(1, count(out, 'Duplicate Row'))
endfunc

func Test_completion()
    call Csv(g:test_data)
    call assert_equal("1\n2\n3", csv#SortComplete('', '', 0))
    call assert_equal(['1', '2', '3'], getcompletion('Sort ', 'cmdline'))
endfunc

func Test_SearchInColumn_quoted_fields()
    call Csv(['a,b,c', '"p,foo",x,y', 'x,"q,foo",y', '"foo",bar,y'])
    SearchInColumn 1 /foo/
    call assert_equal(2, line('.'))
    normal! n
    call assert_equal(4, line('.'))
    call cursor(1, 1)
    SearchInColumn 2 /foo/
    call assert_equal(3, line('.'))
    call assert_match('not found in column 1', Out('SearchInColumn 1 /bar/'))
endfunc

func Test_Analyze_skips_comments_and_header()
    let g:csv_comment = '#'
    call Csv(['#x,y', '#x,y', 'h,i', 'a,1', 'a,2', 'b,3'])
    let out = Out('Analyze 1')
    call assert_match('01\s\+02\s\+67%\s\+a', out)
    call assert_match('column 1: 2', out)
endfunc

call RunTests()

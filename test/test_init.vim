" Delimiter detection, configuration variables, commands and mappings
source test/util/runner.vim

func Test_detect_delimiters()
    for delim in [',', ';', '|', "\t", '^', ':']
        call Csv([join(['a', 'b', 'c'], delim), join(['1', '2', '3'], delim)])
        call assert_equal(delim, b:delimiter)
    endfor
endfunc

func Test_most_frequent_delimiter_wins()
    call Csv(['a;b;c', '1,5;2;3', '4;5;6'])
    call assert_equal(';', b:delimiter)
endfunc

func Test_detection_keeps_buffer_cursor_and_search()
    call Csv(g:test_data)
    call cursor(3, 2)
    let @/ = 'keepme'
    CSVInit
    call assert_equal(g:test_data, Buf())
    call assert_equal([3, 2], [line('.'), col('.')])
    call assert_equal('keepme', @/)
endfunc

func Test_no_delimiter_falls_back_to_comma()
    let msg = Messages('call Csv(["abc", "def"])')
    call assert_match('No delimiter found', msg)
    call assert_equal(',', b:delimiter)
endfunc

func Test_default_delim()
    let g:csv_default_delim = ';'
    let msg = Messages('call Csv(["abc", "def"])')
    call assert_notmatch('No delimiter found', msg)
    call assert_equal(';', b:delimiter)
endfunc

func Test_default_delim_does_not_override_detection()
    let g:csv_default_delim = ';'
    call Csv(g:test_data)
    call assert_equal(',', b:delimiter)
endfunc

func Test_csv_delim_overrides_detection()
    let g:csv_delim = ';'
    call Csv(['a,b,c;d', '1,2,3;4'])
    call assert_equal(';', b:delimiter)
    call assert_equal(2, csv#MaxColumns())
endfunc

func Test_csv_delim_test_restricts_candidates()
    let g:csv_delim_test = ';|'
    call Csv(['a,b,c;d', '1,2,3;4'])
    call assert_equal(';', b:delimiter)
endfunc

func Test_csv_delim_test_allows_other_delimiters()
    let g:csv_delim_test = '#,'
    call Csv(['a#b#c', '1#2#3'])
    call assert_equal('#', b:delimiter)
    call assert_equal(3, csv#MaxColumns())
endfunc

func Test_csv_start_end_limits_detection()
    let g:csv_start = 1
    let g:csv_end = 2
    call Csv(['a;b', '1;2', 'x,y,z,z,z,z', 'x,y,z,z,z,z'])
    call assert_equal(';', b:delimiter)
endfunc

func Test_CSVInit_redetects_delimiter()
    call Csv(g:test_data)
    call setline(1, map(Buf(), 'tr(v:val, ",", ";")'))
    CSVInit
    call assert_equal(';', b:delimiter)
    call assert_equal(3, csv#MaxColumns())
endfunc

func Test_CSVInit_bang_keeps_delimiter()
    " :h CSVInit: with the bang, b:delimiter is kept
    call Csv(['a,b,c;d', '1,2,3;4'])
    let b:delimiter = ';'
    CSVInit!
    call assert_equal(';', b:delimiter)
endfunc

func Test_quoted_delimiter_is_part_of_field()
    call Csv(['a,b,c', '1,"x,y",3', '"p ""q"", r",5,6'])
    call assert_equal(3, csv#MaxColumns())
    call assert_equal('"x,y"', CSVField(2, 2))
    call assert_equal('"p ""q"", r"', CSVField(1, 3))
    call assert_equal('6', CSVField(3, 3))
endfunc

func Test_strict_columns_ignores_quotes()
    let g:csv_strict_columns = 1
    call Csv(['a,b,c', '1,"x,y",3'])
    call assert_equal(4, csv#MaxColumns())
endfunc

func Test_custom_column_pattern()
    let g:csv_col = '[^,]*,'
    call Csv(['a,b,c,', '1,2,3,'])
    call assert_equal('[^,]*,', b:col)
    call assert_equal('2', CSVField(2, 2))
endfunc

func Test_csv_nl_changes_column_pattern()
    let g:csv_nl = 1
    call Csv(['a,b', '1,2'])
    call assert_match('\V\_[^"]', b:col)
endfunc

func Test_comment_marker()
    let g:csv_comment = '#'
    call Csv(['a,b', '#x', '1,2'])
    call assert_equal('#', b:csv_cmt[0])
    call assert_true(csv#ValidComment())
endfunc

func Test_comment_marker_with_end()
    let g:csv_comment = '/*%s*/'
    call Csv(['a,b', '1,2'])
    call assert_equal(['/*', '*/'], b:csv_cmt)
endfunc

func Test_headerline_is_first_line_after_comments()
    let g:csv_comment = '#'
    call Csv(['# one', '# two', 'name,qty', 'apple,3'])
    call assert_equal(3, b:csv_headerline)
    call cursor(4, 7)
    call assert_equal('qty', CSVCol(1))
endfunc

func Test_local_options()
    call Csv(g:test_data)
    call assert_equal([0, 0, 0], [&l:sol, &l:tw, &l:wrap])
    call assert_equal([2, 'nc'], [&l:cole, &l:cocu])
endfunc

func Test_no_conceal()
    let g:csv_no_conceal = 1
    call Csv(g:test_data)
    call assert_equal(0, &l:cole)
endfunc

func Test_commands_have_csv_alias()
    call Csv(g:test_data)
    for cmd in ['AddColumn', 'Analyze', 'ArrangeColumn', 'AvgCol', 'Column',
        \ 'ColumnWidth', 'ConvertData', 'CountCol', 'DeleteColumn',
        \ 'DupColumn', 'Duplicates', 'Filters', 'HeaderToggle',
        \ 'HiColumn', 'HistogramCol', 'MaxCol', 'MedianCol', 'MinCol',
        \ 'MoveColumn', 'NewDelimiter', 'NewRecord', 'NrColumns',
        \ 'PopStdCol', 'PopVarCol', 'SearchInColumn', 'SmplStdCol',
        \ 'SmplVarCol', 'Sort', 'Substitute', 'SumCol', 'SumRow',
        \ 'Transpose', 'UnArrangeColumn', 'VHeaderToggle',
        \ 'VertFold', 'WhatColumn']
        call assert_equal(2, exists(':' . cmd), cmd)
        call assert_equal(2, exists(':CSV' . cmd), 'CSV' . cmd)
    endfor
    for cmd in ['CSVFixed', 'CSVInit', 'CSVTabularize']
        call assert_equal(2, exists(':' . cmd), cmd)
    endfor
endfunc

func Test_Header_commands_are_defined()
    call Csv(g:test_data)
    for cmd in ['Header', 'VHeader', 'CSVHeader', 'CSVVHeader']
        call assert_equal(2, exists(':' . cmd), cmd)
    endfor
endfunc

func Test_commands_and_mappings_are_buffer_local()
    call Csv(g:test_data)
    call assert_equal(1, maparg('W', 'n', 0, 1).buffer)
    enew
    call assert_equal(0, exists(':WhatColumn'))
    call assert_equal('', maparg('W', 'n'))
endfunc

func Test_default_mappings()
    call Csv(g:test_data)
    for key in ['W', 'L', 'E', 'H', 'K', 'J', '<C-Right>', '<C-Left>',
        \ '<Up>', '<Down>', '<CR>', '<Space>', '<BS>']
        call assert_match('csv#', maparg(key, 'n'), key)
    endfor
    for key in ['if', 'af', 'iL']
        call assert_match('csv#', maparg(key, 'x'), key)
        call assert_notequal('', maparg(key, 'o'), key)
    endfor
    call assert_equal('J', maparg('\J', 'n'))
    call assert_equal('K', maparg('\K', 'n'))
endfunc

func Test_nomap_variables()
    let g:csv_nomap_cr = 1
    let g:csv_nomap_c_left = 1
    let g:csv_nomap_w = 1
    call Csv(g:test_data)
    call assert_equal('', maparg('<CR>', 'n'))
    call assert_equal('', maparg('<C-Left>', 'n'))
    call assert_equal('', maparg('W', 'n'))
    call assert_notequal('', maparg('<C-Right>', 'n'))
endfunc

func Test_no_maps()
    for var in ['no_csv_maps', 'no_plugin_maps']
        let g:[var] = 1
        call Csv(g:test_data)
        call assert_equal('', maparg('W', 'n'), var)
        call assert_equal('', maparg('<CR>', 'n'), var)
        call assert_equal(2, exists(':WhatColumn'), var)
        unlet g:[var]
    endfor
endfunc

func Test_bind_B()
    let g:csv_bind_B = 1
    call Csv(g:test_data)
    call assert_match('csv#MoveCol(-1', maparg('B', 'n'))
    call assert_equal('', maparg('E', 'n'))
endfunc

func Test_undo_ftplugin()
    call Csv(g:test_data)
    call assert_equal(2, exists(':WhatColumn'))
    set filetype=text
    call assert_equal(0, exists(':WhatColumn'))
    call assert_equal(0, exists(':CSVWhatColumn'))
    call assert_equal('', maparg('W', 'n'))
    call assert_equal('', maparg('<CR>', 'n'))
    call assert_equal('', maparg('if', 'x'))
    call assert_false(exists('b:delimiter'))
    call assert_false(exists('b:col'))
    call assert_equal(&g:wrap, &l:wrap)
endfunc

func Test_empty_buffer()
    call Csv([''])
    call assert_equal('csv', &filetype)
    call assert_equal('', CSV_WCol())
endfunc

call RunTests()

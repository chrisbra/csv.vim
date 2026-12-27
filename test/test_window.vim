" Header windows, tables and vertical folding
source test/util/runner.vim
scriptencoding utf-8

func s:Header(arg)
    exe 'silent Header' a:arg
endfunc

func s:VHeader(arg)
    exe 'silent VHeader' a:arg
endfunc

func s:Csv(...)
    call call('Csv', a:000)
    file header.csv
endfunc

func Test_Header()
    call s:Csv(g:test_data)
    let win = win_getid()
    call s:Header('')
    call assert_equal(2, winnr('$'))
    call assert_equal(win, win_getid())
    call assert_equal(['name,qty,price'], getbufline(winbufnr(1), 1, '$'))
    call assert_equal(1, winheight(1))
    call assert_equal([1, 1], [&l:scrollbind, getwinvar(1, '&scrollbind')])
    call assert_equal('nofile', getbufvar(winbufnr(1), '&buftype'))
    Header!
    call assert_equal(1, winnr('$'))
    call assert_equal(g:test_data, Buf())
    call assert_false(exists('b:csv_SplitWindow'))
endfunc

func Test_Header_lines()
    call s:Csv(g:test_data)
    call s:Header('3')
    call assert_equal(g:test_data[:2], getbufline(winbufnr(1), 1, '$'))
    call assert_equal(3, winheight(1))
endfunc

func Test_Header_uses_headerline()
    call s:Csv(g:test_data, {'csv_headerline': 2})
    call s:Header('')
    call assert_equal(g:test_data[:1], getbufline(winbufnr(1), 1, '$'))
endfunc

func Test_Header_replaces_existing_header()
    call s:Csv(g:test_data)
    call s:Header('1')
    call s:Header('2')
    call assert_equal(2, winnr('$'))
    call assert_equal(2, winheight(1))
endfunc

func Test_HeaderToggle()
    call s:Csv(g:test_data)
    silent HeaderToggle
    call assert_equal(2, winnr('$'))
    silent HeaderToggle
    call assert_equal(1, winnr('$'))
endfunc

func s:TrimmedLines(buf)
    return map(getbufline(a:buf, 1, '$'), 'trim(v:val)')
endfunc

func Test_VHeader()
    call s:Csv(g:test_data)
    call s:VHeader('')
    call assert_equal(2, winnr('$'))
    call assert_equal(['name', 'apple', 'pear', 'fig', 'apple'],
        \ s:TrimmedLines(winbufnr(1)))
    call assert_equal(winheight(1), winheight(2))
    VHeader!
    call assert_equal(1, winnr('$'))
endfunc

func Test_VHeader_specific_column()
    call s:Csv(g:test_data)
    call s:VHeader('2!')
    call assert_equal(['qty', '3', '10', '7', '5'],
        \ s:TrimmedLines(winbufnr(1)))
endfunc

func Test_VHeader_count()
    call s:Csv(g:test_data)
    call s:VHeader('2')
    call assert_equal(['name,qty', 'apple,3', 'pear,10', 'fig,7', 'apple,5'],
        \ map(getbufline(winbufnr(1), 1, '$'), 'substitute(v:val, " ", "", "g")'))
endfunc

func Test_VHeaderToggle()
    call s:Csv(g:test_data)
    silent VHeaderToggle
    call assert_equal(2, winnr('$'))
    silent VHeaderToggle
    call assert_equal(1, winnr('$'))
endfunc

func Test_Header_unnamed_buffer()
    call Csv(g:test_data)
    silent HeaderToggle
    call assert_equal(2, winnr('$'))
endfunc

func Test_Header_several_files()
    badd other.csv
    call s:Csv(g:test_data)
    silent HeaderToggle
    call assert_equal(2, winnr('$'))
endfunc

func Test_Tabularize()
    call Csv(['a,bb', '111,2'])
    CSVTabularize
    call assert_equal(2, winnr('$'))
    call assert_equal([
        \ '┌───┬──┐',
        \ '│  a│bb│',
        \ '├───┼──┤',
        \ '│111│ 2│',
        \ '└───┴──┘'], Buf())
    " original buffer is unchanged
    wincmd p
    call assert_equal(['a,bb', '111,2'], Buf())
endfunc

func Test_Tabularize_ascii()
    let g:csv_table_use_ascii = 1
    call Csv(['a,bb', '111,2'])
    CSVTabularize
    call assert_equal([
        \ '+------+',
        \ '|  a|bb|',
        \ '|---+--|',
        \ '|111| 2|',
        \ '+------+'], Buf())
endfunc

func Test_Tabularize_bang_separates_rows()
    call Csv(['a,b', '1,2', '3,4', '5,6'])
    CSVTabularize!
    call assert_equal([
        \ '┌─┬─┐',
        \ '│a│b│',
        \ '├─┼─┤',
        \ '│1│2│',
        \ '├─┼─┤',
        \ '│3│4│',
        \ '├─┼─┤',
        \ '│5│6│',
        \ '└─┴─┘'], Buf())
endfunc

func Test_Tabularize_range()
    call Csv(['a,b', '1,2', '3,4', '5,6'])
    1,2CSVTabularize
    call assert_equal(['┌─┬─┐', '│a│b│', '├─┼─┤', '│1│2│', '└─┴─┘'], Buf())
endfunc

func Test_Tabularize_leftalign()
    let g:csv_table_leftalign = 1
    call Csv(['a,bb', '111,2'])
    CSVTabularize
    call assert_equal(['│a  │bb│', '│111│2 │'], [getline(2), getline(4)])
    wincmd p
    call assert_false(exists('b:csv_arrange_leftalign'))
endfunc

func Test_CSVTable()
    runtime plugin/csv.vim
    enew!
    call setline(1, ['text', '', 'a,bb', '111,2', '', 'more'])
    setfiletype text
    " :CSVTable sets 'lazyredraw', so Vim checks for typed characters. Provide
    " one, otherwise Vim exits if stdin is closed (see s:CheckFinished())
    call feedkeys("\<Ignore>", 'n')
    3,4CSVTable
    let found = ''
    for win in range(1, winnr('$'))
        let lines = getbufline(winbufnr(win), 1, '$')
        if lines[0] =~# '^┌'
            let found = lines
        endif
    endfor
    call assert_equal(['┌───┬──┐', '│  a│bb│', '├───┼──┤', '│111│ 2│',
        \ '└───┴──┘'], found)
endfunc

func Test_CSVTable_refuses_csv_files()
    runtime plugin/csv.vim
    call Csv(g:test_data)
    call assert_match('use the :CSVTabularize command', Out('CSVTable'))
    call assert_equal(g:test_data, Buf())
endfunc

func Test_VertFold()
    call Csv(g:test_data)
    VertFold 1
    call assert_match('CSVFold', execute('syntax list CSVFold'))
    call assert_equal('CSVFold', synIDattr(synID(2, 1, 0), 'name'))
    VertFold!
    call assert_notequal('CSVFold', synIDattr(synID(2, 1, 0), 'name'))
endfunc

func Test_Tabularize_bang_ascii()
    let g:csv_table_use_ascii = 1
    call Csv(['a,b', '1,2', '3,4'])
    CSVTabularize!
    call assert_equal(['+---+', '|a|b|', '|-+-|', '|1|2|', '|-+-|', '|3|4|',
        \ '+---+'], Buf())
endfunc

func Test_Tabularize_bang_single_row()
    call Csv(['a,b', '1,2'])
    CSVTabularize!
    call assert_equal(['┌─┬─┐', '│a│b│', '├─┼─┤', '│1│2│', '└─┴─┘'], Buf())
endfunc

call RunTests()

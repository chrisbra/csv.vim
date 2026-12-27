" Syntax highlighting and filetype detection
source test/util/runner.vim
scriptencoding utf-8

func s:Group(lnum, col)
    return synIDattr(synID(a:lnum, a:col, 1), 'name')
endfunc

func Test_columns_alternate()
    call Csv(['a,b,c', 'd,e,f'])
    call assert_equal('csv', b:current_syntax)
    for lnum in [1, 2]
        let groups = map([1, 3, 5], 's:Group(lnum, v:val)')
        call assert_match(lnum == 1 ? '^CSVColumnHeader' : '^CSVColumn\(Odd\|Even\)', groups[0])
        call assert_notequal(groups[0], groups[1])
        call assert_equal(groups[0], groups[2])
    endfor
endfunc

func Test_delimiter_is_concealed()
    call Csv(['a,b,c', 'd,e,f'])
    call assert_equal('CSVDelimiter', s:Group(2, 2))
    call assert_equal([1, '│'], synconcealed(2, 2)[:1])
endfunc

func Test_delimiter_is_not_concealed()
    let g:csv_no_conceal = 1
    call Csv(['a,b,c', 'd,e,f'])
    call assert_equal(0, synconcealed(2, 2)[0])
endfunc

func Test_comments()
    let g:csv_comment = '#'
    call Csv(['a,b', '#x,y', '1,2'])
    call assert_equal('CSVComment', s:Group(2, 1))
    call assert_equal('CSVComment', s:Group(2, 4))
    call assert_notequal('CSVComment', s:Group(3, 1))
endfunc

func Test_header_group_uses_headerline()
    call Csv(['a,b', 'c,d', 'e,f'], {'csv_headerline': 2})
    call assert_match('^CSVColumnHeader', s:Group(2, 1))
    call assert_notmatch('^CSVColumnHeader', s:Group(3, 1))
endfunc

func Test_fixed_width()
    call Csv(['aaabbbccc', 'dddeeefff'], {'csv_fixed_width': '1,4,7'})
    call assert_equal(['CSVColumnEven', 'CSVColumnOdd', 'CSVColumnEven'],
        \ map([1, 4, 7], 's:Group(2, v:val)'))
endfunc

func s:Edit(ext, lines)
    let file = tempname() . '.' . a:ext
    call writefile(a:lines, file)
    exe 'edit' fnameescape(file)
    call delete(file)
endfunc

func Test_filetype_detection()
    for ext in ['csv', 'dat']
        call s:Edit(ext, ['a;b', '1;2'])
        call assert_equal('csv', &filetype, ext)
        call assert_equal(';', b:delimiter, ext)
    endfor
    for ext in ['tsv', 'tab']
        call s:Edit(ext, ["a\tb", "1\t2"])
        call assert_equal('csv', &filetype, ext)
        call assert_equal("\t", b:delimiter, ext)
    endfor
endfunc

func Test_tsv_always_uses_tab()
    call s:Edit('tsv', ["a,b,c\td", "1,2,3\t4"])
    call assert_equal("\t", b:delimiter)
endfunc

func Test_csv_delim_overrides_tsv()
    let g:csv_delim = ','
    call s:Edit('tsv', ["a,b\tc", "1,2\t3"])
    call assert_equal(',', b:delimiter)
endfunc

call RunTests()

" Dynamic filters
source test/util/runner.vim

func Test_filter_matching()
    call Csv(g:test_data)
    call cursor(2, 1)
    call Keys("\<CR>")
    call assert_equal([1, 2, 5], Visible())
    call Keys("\<BS>")
    call assert_equal([1, 2, 3, 4, 5], Visible())
    call assert_false(&l:foldenable)
endfunc

func Test_filter_not_matching()
    call Csv(g:test_data)
    call cursor(2, 1)
    call Keys("\<Space>")
    call assert_equal([1, 3, 4], Visible())
endfunc

func Test_filters_are_combined()
    call Csv(['a,b,c', 'x,1,p', 'x,2,p', 'y,1,p', 'x,1,q'])
    call cursor(2, 1)
    call Keys("\<CR>")
    call assert_equal([1, 2, 3, 5], Visible())
    call cursor(2, 3)
    call Keys("\<CR>")
    call assert_equal([1, 2, 5], Visible())
    call cursor(2, 5)
    call Keys("\<Space>")
    call assert_equal([1, 5], Visible())
    " removed in reverse order
    call Keys("\<BS>")
    call assert_equal([1, 2, 5], Visible())
    call Keys("\<BS>")
    call assert_equal([1, 2, 3, 5], Visible())
    call Keys("\<BS>")
    call assert_equal([1, 2, 3, 4, 5], Visible())
endfunc

func Test_filter_matches_complete_field()
    call Csv(['a,b', '1,x', '11,x', '1,y', '21,x'])
    call cursor(2, 1)
    call Keys("\<CR>")
    call assert_equal([1, 2, 4], Visible())
endfunc

func Test_filter_value_is_literal()
    call Csv(['a,b', 'x.y*,1', 'xzy,1', 'x.y*,2', 'c:\dir,3', 'c:\dir,4'])
    call cursor(2, 1)
    call Keys("\<CR>")
    call assert_equal([1, 2, 4], Visible())
    call Keys("\<BS>")
    call cursor(5, 1)
    call Keys("\<CR>")
    call assert_equal([1, 5, 6], Visible())
endfunc

func Test_filter_last_column()
    call Csv(['a,b', '1,x', '2,y', '3,x'])
    call cursor(2, 3)
    call Keys("\<CR>")
    call assert_equal([1, 2, 4], Visible())
endfunc

func Test_filter_works_when_arranged()
    call Csv(g:test_data)
    %ArrangeColumn
    call cursor(2, 5)
    call Keys("\<CR>")
    call assert_equal([1, 2, 5], Visible())
endfunc

func Test_filter_folds_comments()
    let g:csv_comment = '#'
    call Csv(['a,b', '1,x', '#1,x', '1,y', '2,z'])
    call cursor(2, 1)
    call Keys("\<CR>")
    call assert_equal([1, 2, 4], Visible())
endfunc

func Test_filter_headerline()
    call Csv(['1,x', '2,y', '1,z'], {'csv_headerline': 0})
    call cursor(2, 1)
    call Keys("\<CR>")
    call assert_equal([2], Visible())
endfunc

func Test_move_folds()
    let g:csv_move_folds = 1
    call Csv(g:test_data)
    call cursor(5, 1)
    call Keys("\<CR>")
    call assert_equal(['name,qty,price', 'apple,3,1.50', 'apple,5,1.25',
        \ 'pear,10,2.25', 'fig,7,0.75'], Buf())
endfunc

func Test_Filters_output()
    call Csv(g:test_data)
    call assert_match('No active filter', Out('Filters'))
    call cursor(2, 1)
    call Keys("\<CR>")
    call cursor(2, 7)
    call Keys("\<Space>")
    let lines = split(Out('Filters'), "\n")
    call assert_match('^Nr\s\+Match\s\+Col\s\+Name\s\+Value', lines[0])
    call assert_match('^\d\+\s\++\s\+01\s.*\sapple$', lines[2])
    call assert_match('^\d\+\s\+-\s\+02\s.*\s3$', lines[3])
endfunc

func Test_Filters_output_shows_column_name()
    call Csv(g:test_data)
    call cursor(2, 7)
    call Keys("\<CR>")
    call assert_match('\sqty\s', split(Out('Filters'), "\n")[2])
endfunc

func Test_Filters_bang()
    call Csv(g:test_data)
    call assert_match('No filters defined', Out('Filters!'))
    call cursor(2, 1)
    call Keys("\<CR>")
    setlocal foldexpr=0
    call assert_equal([1, 2, 3, 4, 5], Visible())
    Filters!
    call assert_equal([1, 2, 5], Visible())
endfunc

func Test_foldtext()
    call Csv(g:test_data)
    call cursor(2, 1)
    call Keys("\<CR>")
    call assert_match('lines hidden', foldtextresult(3))
endfunc

func Test_foldtext_is_restored_after_several_filters()
    call Csv(g:test_data)
    call cursor(2, 1)
    call Keys("\<CR>")
    call cursor(2, 7)
    call Keys("\<CR>")
    call Keys("\<BS>")
    call Keys("\<BS>")
    call assert_equal(&g:foldtext, &l:foldtext)
endfunc

func Test_disable_fdt()
    let g:csv_disable_fdt = 1
    call Csv(g:test_data)
    let fdt = &l:foldtext
    call cursor(2, 1)
    call Keys("\<CR>")
    call assert_equal(fdt, &l:foldtext)
endfunc

let s:empty = ['first,middle,last', 'a,,c', ',x,d', 'b,y,e', ',z,f', 'q,,r']

func Test_filter_empty_field()
    call Csv(s:empty)
    call cursor(2, 3)
    call Keys("\<CR>")
    call assert_equal([1, 2, 6], Visible())
endfunc

func Test_filter_not_matching_empty_first_field()
    call Csv(s:empty)
    call cursor(3, 1)
    call Keys("\<Space>")
    call assert_equal([1, 2, 4, 6], Visible())
endfunc

func Test_filter_empty_field_move_folds()
    let g:csv_move_folds = 1
    call Csv(s:empty)
    call cursor(2, 3)
    call Keys("\<CR>")
    call assert_equal(['first,middle,last', 'a,,c', 'q,,r'], getline(1, 3))
endfunc

func Test_filter_empty_field_when_arranged()
    call Csv(s:empty)
    %ArrangeColumn
    call cursor(2, match(getline(2), ',') + 2)
    call Keys("\<CR>")
    call assert_equal([1, 2, 6], Visible())
endfunc

call RunTests()

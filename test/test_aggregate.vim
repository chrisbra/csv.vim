" Commands and functions that calculate a value from a column or row
source test/util/runner.vim
scriptencoding utf-8

func Test_SumCol()
    call Csv(g:test_data)
    call assert_equal('25.0', Out('SumCol 2'))
    call assert_equal('25.0', b:csv_result)
    call assert_equal('5.75', Out('SumCol 3'))
endfunc

func Test_SumCol_current_column()
    call Csv(g:test_data)
    call cursor(2, 7)
    call assert_equal('25.0', Out('SumCol'))
endfunc

func Test_SumCol_range()
    call Csv(g:test_data)
    call assert_equal('17.0', Out('3,4SumCol 2'))
endfunc

func Test_SumCol_range_with_header()
    call Csv(g:test_data)
    call assert_equal('13.0', Out('1,3SumCol 2'))
endfunc

func Test_SumCol_ignores_empty_text_and_blanks()
    call Csv(['a,b', '1,x', ',x', ' 2 ,x', 'foo,x', '-4,x', '1e2,x'])
    call assert_equal('99.0', Out('SumCol 1'))
endfunc

func Test_SumCol_number_format()
    call Csv(['a;b', '1.000,5;1', '2,25;1'])
    call assert_equal('1002.75', Out('SumCol 1 /.:,/'))
    let b:csv_thousands_sep = '.'
    let b:csv_decimal_sep = ','
    call assert_equal('1002.75', Out('SumCol 1'))
endfunc

func Test_SumCol_partial_number_format()
    call Csv(['a;b', '1 000.5;1', '2.25;1'])
    call assert_equal('1002.75', Out('SumCol 1 / :/'))
    call assert_match('Numberformat wrong', Out('SumCol 1 /x/'))
endfunc

func Test_SumCol_skips_comments()
    let g:csv_comment = '#'
    call Csv(['a,b', '1,2', '#5,6', '3,4'])
    call assert_equal('4.0', Out('SumCol 1'))
endfunc

func Test_SumCol_range_after_comment()
    let g:csv_comment = '#'
    call Csv(['a,b', '#5,6', '1,2', '3,4', '7,8'])
    call assert_equal('4.0', Out('3,4SumCol 1'))
endfunc

func Test_SumCol_only_visible_lines()
    call Csv(g:test_data)
    call cursor(2, 1)
    call Keys("\<CR>")
    call assert_equal('8.0', Out('SumCol 2'))
endfunc

func Test_SumCol_without_header()
    call Csv(['1,2', '3,4'], {'csv_headerline': 0})
    call assert_equal('4.0', Out('SumCol 1'))
endfunc

func Test_SumCol_keeps_cursor()
    call Csv(g:test_data)
    call cursor(3, 6)
    silent SumCol 1
    call assert_equal([3, 6], [line('.'), col('.')])
endfunc

func Test_SumRow()
    call Csv(g:test_data)
    call cursor(2, 1)
    call assert_equal('Sum of line 2: 4.5', Out('SumRow'))
    call assert_equal('Sum of line 3: 12.25', Out('3SumRow'))
endfunc

func Test_SumRow_format()
    call Csv(['a;b', '1.000,5;1'])
    call assert_equal('Sum of line 2: 1001.5', Out('2SumRow /.:,/'))
endfunc

func Test_AvgCol()
    call Csv(g:test_data)
    call assert_equal('6.25', Out('AvgCol 2'))
endfunc

func Test_AvgCol_ignores_empty()
    call Csv(['a,b', '2,x', ',x', '4,x'])
    call assert_equal('3.0', Out('AvgCol 1'))
endfunc

func Test_AvgCol_only_empty_values()
    call Csv(['a,b', ',x', ',x'])
    call assert_equal('0.0', Out('AvgCol 1'))
endfunc

func Test_MedianCol()
    call Csv(g:test_data)
    call assert_equal('6.0', Out('MedianCol 2'))
    call assert_equal('7.0', Out('2,4MedianCol 2'))
endfunc

func Test_variance_and_stddev()
    " mean 5, squared deviations: 32
    call Csv(['a,b'] + map([2, 4, 4, 4, 5, 5, 7, 9], 'v:val . ",x"'))
    call assert_equal('4.0', Out('PopVarCol 1'))
    call assert_equal('2.0', Out('PopStdCol 1'))
    call AssertNear(32 / 7.0, str2float(Out('SmplVarCol 1')))
    call AssertNear(sqrt(32 / 7.0), str2float(Out('SmplStdCol 1')))
endfunc

func Test_MaxCol_MinCol()
    call Csv(g:test_data)
    call assert_equal('[10.0, 7.0, 5.0, 3.0]', Out('MaxCol 2'))
    call assert_equal('[3.0, 5.0, 7.0, 10.0]', Out('MinCol 2'))
endfunc

func Test_MaxCol_returns_10_values()
    call Csv(['a,b'] + map(range(1, 20), 'v:val . ",x"'))
    call assert_equal(map(range(20, 11, -1), 'v:val * 1.0'), CSVMax(1, '', '', ''))
    call assert_equal(map(range(1, 10), 'v:val * 1.0'), CSVMin(1, '', '', ''))
endfunc

func Test_MaxCol_distinct()
    call Csv(['a,b', '1,x', '3,x', '3,x', '2,x'])
    call assert_equal('[3.0, 3.0, 2.0, 1.0]', Out('MaxCol 1'))
    call assert_equal('[3.0, 2.0, 1.0]', Out('MaxCol 1 distinct'))
endfunc

func Test_CountCol()
    call Csv(g:test_data)
    call assert_equal('4', Out('CountCol 1'))
    call assert_equal('3', Out('CountCol 1 distinct'))
    call assert_equal('2', Out('3,4CountCol 1'))
endfunc

func Test_HistogramCol()
    let g:csv_histogram_cell = '#'
    call Csv(['a,b'] + map([1, 2, 2, 9], 'v:val . ",x"'))
    let lines = split(Out('HistogramCol 1'), "\n")
    call assert_equal('Count = 4  Min = 1.0  Max = 9.0', lines[1])
    " two bins of width 5
    call assert_equal(['≥ 0.0| 3|###  3', '≥ 5.0| 1|#  1'],
        \ map(lines[3:], 'substitute(v:val, ''|\s*'', "| ", "")'))
endfunc

func Test_HistogramCol_no_values()
    call Csv(['a,b', ',x', ',x'])
    call assert_match('No numeric values', Out('HistogramCol 1'))
endfunc

func Test_public_functions()
    call Csv(g:test_data)
    call assert_equal(25.0, CSVSum(2, '', '', ''))
    call assert_equal(17.0, CSVSum(2, '', 3, 4))
    call assert_equal(4, CSVCount(1, '', '', ''))
    call assert_equal([10.0, 7.0], CSVMax(2, '', 3, 4))
    call assert_equal([7.0, 10.0], CSVMin(2, '', 3, 4))
endfunc

func Test_CSVCount_distinct()
    call Csv(g:test_data)
    call assert_equal(3, CSVCount(1, '', '', '', 1))
endfunc

func Test_CSVSum_format()
    call Csv(['a;b', '1.000,5;1', '2,25;1'])
    call assert_equal(1002.75, CSVSum(1, '/.:,/', '', ''))
endfunc

func Test_CSVAvg()
    " documented at :h CSVAvg(), but does not exist
    call Csv(g:test_data)
    call assert_equal(6.25, CSVAvg(2, '', '', ''))
endfunc

func g:TestProduct(list)
    return eval(join(a:list, '*'))
endfunc

func Test_custom_aggregate_function()
    call Csv(g:test_data)
    call assert_equal(1050, csv#EvalColumn('2', 'g:TestProduct', 1, line('$')))
endfunc

func Test_SumCol_header_after_comments()
    let g:csv_comment = '#'
    call Csv(['#x,y', '#x,y', 'h,i', '1,2', '3,4'])
    call assert_equal('4.0', Out('SumCol 1'))
endfunc

func Test_SumCol_only_header()
    call Csv(g:test_data)
    call assert_equal('0', Out('1SumCol 2'))
endfunc

func Test_CSVMax_format()
    call Csv(['a;b', '1.000,5;1', '2,25;1'])
    call assert_equal([1000.5, 2.25], CSVMax(1, '/.:,/', '', ''))
    call assert_equal([2.25, 1000.5], CSVMin(1, '/.:,/', '', ''))
endfunc

call RunTests()

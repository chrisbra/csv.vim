# Tests

Run all tests from the project root with `make test`, or a single file with

    vim -Nu NONE -i NONE -n -es -S test/test_edit.vim

Failures are written to `test/errors.log`. Only Vim is needed.

| File                   | Covers                                               |
|------------------------|------------------------------------------------------|
| `test_init.vim`        | delimiter detection, configuration, commands, maps   |
| `test_columns.vim`     | querying, searching, highlighting and analyzing      |
| `test_edit.vim`        | add, delete, move, sort, transpose, substitute, ...  |
| `test_arrange.vim`     | (un)arranging columns and the autocommands           |
| `test_aggregate.vim`   | sum, average, variance, histogram, ...               |
| `test_motion.vim`      | normal mode mappings and text objects                |
| `test_filter.vim`      | dynamic filters                                      |
| `test_window.vim`      | header windows, tables, vertical folding             |
| `test_fixedwidth.vim`  | fixed width columns                                  |
| `test_syntax.vim`      | syntax highlighting, filetype detection              |

## Adding tests

Add a function to one of the files, `test/util/runner.vim` finds it by its name
and runs it in a new buffer, with all `g:csv_*` variables removed:

- `Test_*()` must pass.
- `KnownBug_*()` describes the expected behaviour for something that is
  currently broken. It has to fail; once the bug is fixed the runner reports an
  error, until the function is renamed to `Test_*()`.

Use `Csv(lines)` to open a csv buffer, `Buf()` to get its content, `Out(cmd)` to
get the output of a command and `Keys(keys)` to use the mappings.

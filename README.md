# lunit

lunit is a small framework for unit tests. It is written in Lua, a test file is a normal Lua script, and no other program is needed to run it.

[OneLuaPro](https://github.com/OneLuaPro) contains [lunitx](https://github.com/dcurrie/lunit), the version for Lua 5.1 to 5.5 maintained by Doug Currie. It is based on Lunit 0.5 by Michael Roth. There are two modules:

- `lunitx` runs all tests at the end of the script. This is the easiest way, but it has [some limits](#limits-of-lunitx).
- `lunit` contains the same functions, but runs the tests only when [the script says so](#start-the-tests-yourself).

## First test

Save this as `test_text.lua`:

```lua
local lunit = require "lunitx"
local _ENV = lunit.module("text", "seeall")

function test_upper()
   assert_equal("LUA", ("lua"):upper())
end

function test_find()
   local first, last = ("Hello Lua"):find("Lua")
   assert_equal(7, first, "first character")
   assert_equal(8, last, "last character")
end
```

The second test contains a mistake. Run the file:

```cmd
lua test_text.lua
```

```text
Loaded testsuite with 2 tests in 1 testcases.

    .F

3 Assertions checked.

  1) Failure (text.test_find):
test_text.lua:11: expected 8 but was 9
test_text.lua:11: last character

Testsuite finished (1 passed, 1 failed, 0 errors, 0 skipped).
```

Each test is shown as one character:

| Character | Result | Meaning |
|-----------|--------|---------|
| `.` | passed | The test has reached its end. |
| `F` | failed | An assertion was not true. |
| `E` | error | A Lua error has ended the test. The message contains a traceback. |
| `S` | skipped | The test has called [skip](#skip-a-test). |

The exit code is 0 if there are no failures and no errors, otherwise it is 1.

## Writing tests

### Test cases

A test case is a group of tests. It is a table which serves as the environment of the functions that follow, so the tests are written as global functions:

```lua
local lunit = require "lunitx"

local _ENV = lunit.module("first", "seeall")
function test_one() assert_true(true) end

local _ENV = lunit.module("second", "seeall")
function test_two() assert_true(true) end
```

| Function | Description |
|----------|-------------|
| `lunit.module(name [, "seeall"])` | Creates a test case and returns it. With `"seeall"` the tests can use the global variables of Lua. Without it they only see the functions of lunit, not even `print`. |
| `lunit.TEST_CASE(name)` | Creates a test case with `"seeall"`. `local _ENV = lunit.TEST_CASE "name"` also works in Lua 5.1, where `_ENV` has no meaning. |
| `lunit.testcase(table)` | Makes a test case of an existing table. Its field `_NAME` must contain the name. |

- Tests are all functions of a test case whose name begins or ends with `test`, in upper or lower case: `test_find`, `testFind`, `FindTest`.
- A `local` function is never a test, whatever its name is.
- The tests run in a random order which changes from run to run. A test must not depend on another one.
- Two test cases with the same name, also in different files, become one test case with the tests of both. If both contain a function with the same name, only the last one remains.

### Preparation and cleanup

The functions `setup` and `teardown` of a test case run before and after each of its tests. If `setup` fails, neither the test nor `teardown` runs. `teardown` also runs after a test that has failed.

```lua
local lunit = require "lunitx"
local _ENV = lunit.TEST_CASE "file"

local name, file

function setup()
   name = os.tmpname()
   file = assert(io.open(name, "w+"))
end

function teardown()
   file:close()
   os.remove(name)
end

function test_write()
   file:write("one\ntwo\n")
   file:seek("set")
   assert_equal("one", file:read("l"))
   assert_equal("two", file:read("l"))
   assert_nil(file:read("l"))
end
```

### Skip a test

`skip([message])` ends a test that makes no sense on this computer. Skipped tests are counted separately, the exit code remains 0.

```lua
local lunit = require "lunitx"
local _ENV = lunit.TEST_CASE "windows"

function test_drive()
   if package.config:sub(1, 1) ~= "\\" then
      skip "only for Windows"
   end
   assert_match("^%a:", os.getenv "SystemRoot")
end
```

## Assertions

A test case contains these functions, so the tests use them without `lunit.` in front. Outside of a test case they are fields of the module, for example `lunit.assert_equal`.

### Values

`message` is any text that helps to understand a failure. It is always optional.

| Function | Fails |
|----------|-------|
| `assert(value [, message])` | if `value` is `false` or `nil` |
| `assert_true(actual [, message])` | if `actual` is not `true` |
| `assert_false(actual [, message])` | if `actual` is not `false`, also for `nil` |
| `assert_equal(expected, actual [, message])` | if the values are different |
| `assert_not_equal(unexpected, actual [, message])` | if the values are equal |
| `assert_match(pattern, actual [, message])` | if `actual` is not a string or does not match the [Lua pattern](https://www.lua.org/manual/5.5/manual.html#6.5.1) |
| `assert_not_match(pattern, actual [, message])` | if `actual` is not a string or matches the pattern |
| `fail([message])` | always |
| `skip([message])` | never, but ends the test, see [Skip a test](#skip-a-test) |

If they do not fail, the functions with `actual` or `value` return this value and all arguments after it. So `assert` can be used like the function of Lua: `local file = assert(io.open(name))`.

### Types

| Function | Fails |
|----------|-------|
| `assert_nil(actual [, message])` | if `actual` is not `nil` |
| `assert_boolean(actual [, message])` | if `actual` is not a boolean |
| `assert_number(actual [, message])` | if `actual` is not a number |
| `assert_string(actual [, message])` | if `actual` is not a string |
| `assert_table(actual [, message])` | if `actual` is not a table |
| `assert_function(actual [, message])` | if `actual` is not a function |
| `assert_thread(actual [, message])` | if `actual` is not a coroutine |
| `assert_userdata(actual [, message])` | if `actual` is not a userdata |
| `assert_not_nil(actual [, message])` | if `actual` is `nil` |
| `assert_not_boolean(actual [, message])` | if `actual` is a boolean |
| `assert_not_number(actual [, message])` | if `actual` is a number |
| `assert_not_string(actual [, message])` | if `actual` is a string |
| `assert_not_table(actual [, message])` | if `actual` is a table |
| `assert_not_function(actual [, message])` | if `actual` is a function |
| `assert_not_thread(actual [, message])` | if `actual` is a coroutine |
| `assert_not_userdata(actual [, message])` | if `actual` is a userdata |

These functions only return `true` or `false`:

| Function | Returns true |
|----------|--------------|
| `is_nil(value)` | if `value` is `nil` |
| `is_boolean(value)` | if `value` is a boolean |
| `is_number(value)` | if `value` is a number |
| `is_string(value)` | if `value` is a string |
| `is_table(value)` | if `value` is a table |
| `is_function(value)` | if `value` is a function |
| `is_thread(value)` | if `value` is a coroutine |
| `is_userdata(value)` | if `value` is a userdata |

### Errors

These functions call `func` without arguments. Here the optional message comes **first**.

| Function | Fails |
|----------|-------|
| `assert_error([message,] func)` | if `func` does not raise an error |
| `assert_error_match([message,] pattern, func)` | if `func` does not raise an error, or if the error is not a string that matches the Lua pattern |
| `assert_pass([message,] func)` | if `func` raises an error |

```lua
local lunit = require "lunitx"
local _ENV = lunit.TEST_CASE "errors"

local function toAge(text)
   local age = tonumber(text)
   if not age then error("not a number: " .. text) end
   return age
end

function test_wrong()
   assert_error_match("not a number: x", function() toAge("x") end)
end

function test_right()
   assert_pass("a normal age", function() toAge("42") end)
end
```

### Points to note

- `assert_equal` compares with `==`. Two different tables are never equal, even with the same contents. [Penlight](https://github.com/lunarmodules/Penlight) compares the contents, see the example below. The numbers `1` and `1.0` are equal.
- `assert_error` is also satisfied by a typing mistake inside `func`, and by an assertion that fails there. `assert_error_match` is safer.
- A failed assertion is a Lua error. A `pcall` around it hides the failure.
- After `return assert_equal(1, 2)` the message names the line where the test begins, because Lua no longer knows the line of the call. Without `return` it is exact.

```lua
local lunit = require "lunitx"
local tablex = require "pl.tablex"
local pretty = require "pl.pretty"
local _ENV = lunit.TEST_CASE "tables"

local function assert_same(expected, actual)
   if not tablex.deepcompare(expected, actual) then
      fail("expected " .. pretty.write(expected, "")
           .. " but was " .. pretty.write(actual, ""))
   end
end

function test_sort()
   local list = { 3, 1, 2 }
   table.sort(list)
   assert_same({ 1, 2, 3 }, list)
end
```

## Running tests

### Command line

A script with `lunitx` accepts these arguments:

```cmd
lua test_text.lua [options] [more test files]
```

| Option | Description |
|--------|-------------|
| `-t PATTERN`, `--test PATTERN` | Runs only the tests whose name contains the pattern. `*` stands for any text and `?` for one character. Can be given several times. |
| `-r MODULE`, `--runner MODULE` | Uses another [runner](#runners) for the output. |
| `--loadonly` | Loads the test files, but runs no test. |
| `-h`, `--help` | Shows the options. |
| `--` | All arguments after it are test files. |

- The pattern is compared with the name of the function, not with the name of the test case. Upper and lower case are different.
- If no test matches, no test runs, and the exit code is 0.
- `lua test_a.lua test_b.lua test_c.lua` runs the tests of three files together, with one summary. All files can also be run separately.

### Limits of lunitx

`lunitx` starts the tests while Lua is ending, from a finalizer (the metamethod `__gc`). This has consequences for the tests:

- Objects that the main part of the script has created and that need a cleanup are already closed, for example files and databases. Create them in `setup` or in the test.
- The garbage collector no longer works. Memory is not released, `collectgarbage("count")` returns `nil`, weak tables keep their contents and `__gc` is not called for new objects.
- Debug hooks are switched off, so a debugger does not stop at a breakpoint in a test, and tools that measure the coverage see nothing.
- If the script calls `os.exit()`, no test runs.

If one of these points matters, start the tests yourself.

### Start the tests yourself

Load `lunit` instead of `lunitx` and call `lunit.main` at the end of the script. The options of the command line work as well:

```lua
local lunit = require "lunit"
local _ENV = lunit.TEST_CASE "memory"

function test_weak()
   local cache = setmetatable({ {} }, { __mode = "v" })
   collectgarbage()
   assert_nil(cache[1])
end

local stats = lunit.main(arg)
os.exit(stats.failed + stats.errors == 0)
```

Without the last two lines the script would end without running a test, and without a message.

A script that runs several files, which contain only `require "lunit"` and test cases:

```lua
local lunit = require "lunit"
local stats = lunit.main { "test_a.lua", "test_b.lua" }
os.exit(stats.failed + stats.errors == 0)
```

## Module functions

These functions are only needed to control the tests from a script or to write a runner.

| Function or value | Description |
|-------------------|-------------|
| `lunit.main([arguments])` | Reads a list of arguments as on the [command line](#command-line), loads the test files and runs the tests. Returns `lunit.stats`. |
| `lunit.run([patterns])` | Runs all tests, or the tests that match one of the patterns in a list. Returns `lunit.stats`. |
| `lunit.runtest(casename, testname)` | Runs one test with `setup` and `teardown`. |
| `lunit.loadonly()` | Calls the runner without running a test. Returns `lunit.stats`. |
| `lunit.stats` | Table with the numbers `assertions`, `passed`, `failed`, `errors` and `skipped` |
| `lunit.clearstats()` | Sets the numbers to 0. `lunit.run` does this itself. |
| `lunit.testcases()` | Iterator over the names of all test cases |
| `lunit.tests(casename)` | Iterator over the names of the tests in a test case |
| `lunit.setupname(casename)` | Returns the name of the function `setup` as it is written in the test case, or `nil`. |
| `lunit.teardownname(casename)` | The same for `teardown` |
| `lunit.setrunner(runner)` | Sets the [runner](#runners), a table. Returns the previous one. `nil` selects the default. |
| `lunit.getrunner()` | Returns the runner, or `nil` if none is set yet. |
| `lunit.loadrunner(modname)` | Loads a module with `require` and sets it as the runner. |

```lua
local lunit = require "lunit"

local _ENV = lunit.TEST_CASE "list"
function test_a() end
function test_b() end

for casename in lunit.testcases() do
   for testname in lunit.tests(casename) do
      print(casename .. "." .. testname)     --> list.test_a and list.test_b
   end
end
```

## Runners

A runner shows the progress and the results. It is a table with functions, which lunit calls for these events. A function can be missing.

| Event | Called |
|-------|--------|
| `begin()` | before the first test |
| `run(casename, testname)` | before each test |
| `pass(casename, testname)` | after a test that has passed |
| `fail(fullname, where, text, message)` | after a failed assertion. `where` contains the file and the line, `text` the reason and `message` the message of the assertion or `nil`. |
| `err(fullname, text, traceback)` | after an error. `traceback` is a list of lines. |
| `skip(fullname, where, text, message)` | after a skipped test |
| `done()` | after the last test |

`fullname` is `testcase.test`, followed by `:setup` or `:teardown` if the problem has occurred there. The default is the module `lunit.console`. An error in a runner is ignored without a message.

This runner prints the results in the [TAP format](https://testanything.org/), which many tools can read. Save it as `tap.lua`:

```lua
local lunit = require "lunit"

local tap = {}
local count = 0

local function result(status, name, ...)
   count = count + 1
   print(("%s %d - %s"):format(status, count, name))
   for _, text in ipairs { ... } do
      print("# " .. text:gsub("\n", "\n# "))
   end
end

function tap.pass(casename, testname)
   result("ok", casename .. "." .. testname)
end

function tap.fail(fullname, where, text, message)
   result("not ok", fullname, where .. ": " .. text, message)
end

function tap.err(fullname, text, traceback)
   result("not ok", fullname, text, table.concat(traceback, "\n"))
end

function tap.skip(fullname, _, _, message)
   result("ok", fullname .. " # SKIP " .. (message or ""))
end

function tap.done()
   print("1.." .. count)
end

return tap
```

```cmd
lua test_text.lua --runner tap
```

## Test files for Lua 5.1

Older test files and descriptions of lunit use the function `module`, which Lua 5.5 no longer has:

```text
require "lunit"
module("my_testcase", lunit.testcase, package.seeall)
```

Replace these lines, the rest can stay as it is:

```lua
local lunit = require "lunitx"
local _ENV = lunit.TEST_CASE "my_testcase"
```

## Differences to lunitx

OneLuaPro corrects some errors of lunitx 0.8.2:

- Test cases with the same name are merged. The original keeps only the tests of the last one and does not mention the others.
- The traceback of an error contains at most 21 levels. After an endless recursion the original needs many minutes.
- `--help` works.
- Messages name the right line in a coroutine and after a tail call.
- `assert_pass` and `assert_error_match` show the message of an assertion that has failed inside `func`.

The file [CHANGES](https://github.com/OneLuaPro/lunit/blob/master/CHANGES) contains the history of all versions.

## Files and license

The documentation folder of OneLuaPro contains some [examples](examples) and the [tests of lunit itself](test):

```cmd
lua selftest.lua
lua regression.lua
```

lunit is free software under the [MIT license](https://github.com/OneLuaPro/lunit/blob/master/LICENSE). Copyright 2004-2010 Michael Roth, 2011-2018 Doug Currie, 2026 The OneLuaPro project authors.

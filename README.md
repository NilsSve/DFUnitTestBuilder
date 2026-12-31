# DFUnitTestBuilder

What it is:
It looks for DataFlex code that most likely needs a unit test, and writes the [DFUnit](https://github.com/NilsSve/Library-DFUnit) test stubs for it. For a workspace with no tests yet, it sets up a DFUnit test program.

It is a free Windows program, with a `/batch` mode for build servers and scripts.

## Writing stubs, then filling in by an AI coding tool

How to use it:
DFUnitTestBuilder does the part a program does well: it reads the whole workspace, finds the riskiest methods that no unit test calls, writes a test stub for each one, and writes `AGENTS.md` - exact instructions for an AI coding tool, with the commands that compile and run the selected workspace's tests. An AI coding tool does the part that needs the code's purpose: it reads each method and fills in its stub with real values and the result the method should give.

One click starts it: **'3. Fill in stubs...'** opens the AI tool chosen under that button in a console window in the workspace folder, already told to read `AGENTS.md` and fill in the stubs, riskiest first. You watch it work and answer its questions there. Then **'4. Run tests'** shows what passes, and the same button checks failing tests, and later adds more tests where they are thin.

It works with these command-line AI coding tools:

| AI tool | Program | Started as |
| --- | --- | --- |
| Claude Code | `claude` | `claude "<instruction>"` |
| Codex CLI (OpenAI) | `codex` | `codex -c windows.sandbox=elevated -c tui.notifications=false --sandbox workspace-write --ask-for-approval on-request "<instruction>"` |
| Antigravity CLI (Google) | `agy` | `agy -i "<instruction>"` |
| Copilot CLI (GitHub) | `copilot` | `copilot -i "<instruction>"` |
| Other... | any | the command line you type, with `{prompt}` where the instruction goes |

Gemini CLI is not on the list: Google retired it for personal accounts in June 2026, in favour of Antigravity CLI. With a company licence or a paid Gemini API key it still runs: choose Other... and type `gemini -i "{prompt}"`.

The AI CLI tool must be installed and signed in; DFUnitTestBuilder only starts it. The instruction is also copied, so an AI tool in an editor - or one not on the list - can be given it by pasting.

**Codex CLI needs a one-time setup on Windows.** Codex writes in the workspace only through its Windows sandbox, which is not set up when Codex is installed: without it Codex runs read-only, and fills in nothing. Set it up once, from a PowerShell window started **as administrator**:

```
codex sandbox setup --elevated --current-user
```

DFUnitTestBuilder then starts Codex in that sandbox: it may write in the workspace folder, and asks in its window before anything else. It also starts with Codex's notifications off: in a console window they are the computer's beep. No `.codex\config.toml` is needed in the workspace.

## What it does

- **Analyze** reads every source file of a DataFlex workspace (`.sws`, JSON or INI format), and the coverage file its DFUnit test program wrote when it ran with `--coverage`. With no tests yet, every method counts as untested.
- It ranks the methods no test calls by risk - how much they decide (`If`, `Case`, loops), how long they are, and how many places call them - and says why, in plain words. Methods in views, dialogs and programs are only counted per file, not ranked: they are hard to test with DFUnit. So are the methods of a window class, in any file - a class based on a form, button, check box, container, panel, view or COM control, the CodeJock grid too; a Grid's, List's or TreeView's methods are ranked lower, as a test has to give the list its items first. A method that only writes to the screen, or returns at once so that its other lines never run, is not worth a test on its own - nor is a `Construct_Object` with no decision: every test that makes the object runs it. A program in a folder of its own under AppSrc (`Grids/Grids.src`) has its folder read too. The COM proxy classes the Studio generates are skipped: each method only passes a call on to the COM object.
- **Set up test program** writes a test program for a workspace that has none: `UnitTests.src`, its project file, its root fixture and the test stubs, in the workspace's `DFUnitTests` folder, the same folder as the builder's report and the kept tests. The workspace file is changed to name that folder and the test program; the old one is kept beside it, as a `.bak` file. Before a folder is added to the workspace's source folders - here, or when the tests are kept in `DFUnitTests` - the question names each place (file and line) where the workspace's code takes its list of source folders as one folder: `psAppSrcPath` with no `PathAtIndex`, which breaks once there is more than one. When another workspace file in the same folder has the test program - a library whose tests are in a workspace file of their own, say - step 2 is **Open test workspace...** instead: it opens that file and analyzes it.
- **DFUnit, installed for you.** There are several DFUnit variants; the one the builder installs is RDC DFUnit, the package from [NilsSve/Library-DFUnit](https://github.com/NilsSve/Library-DFUnit), version 0.1.7. It records which methods the tests call (`--coverage`), which the analysis reads. When the workspace does not have DFUnit - neither as a library nor as a package - Set up test program asks whether to install it. Yes adds that package to the workspace file, and DataFlex's `df-cli` installs it into the workspace at once: from GitHub, when this computer does not have that version yet (that can take a minute). The same question comes when the workspace has a test program already, but DFUnit is not installed. `/batch /program` installs it without asking. A workspace that has DFUnit already - as a library or a package, of any variant - keeps it as it is. With Data Access's DFUnit, or an RDC DFUnit before 0.1.3, the tests run without coverage; with the earliest DFUnit, whose tests run from a view of the program, Set up test program writes nothing - use Write test stubs.
- **Write test stubs** writes the report, `TestCoverageReport.txt`, and a DFUnit test fixture file per source file, with a test stub for each of the riskiest methods that have neither a test nor a stub yet: 20, 50 or 100 new stubs each time - the 'New test stubs each time' box - or all the methods left. They go into the workspace's `DFUnitTests` folder, the stubs into its `Stubs` folder; no source file is changed.
- **A stub is a start, not a test.** The program cannot know what values to pass to a method, or what it should return or change - only the code's purpose tells that. So each stub declares the parameters, calls the method, and fails with a TODO. After a run, fill in the stubs: by hand, or with an AI coding tool.
- **Instructions for an AI coding tool.** Beside the stubs go `AGENTS.md` - the riskiest methods, how to fill in a stub, and the exact commands that compile and run this workspace's test program - and a `CLAUDE.md` that brings it in for Claude Code. **3. Fill in stubs...** starts the AI tool chosen under it - Claude Code, Codex CLI, Antigravity CLI, Copilot CLI, or another one's command line - in a console window in the workspace folder, with the prompt to read `AGENTS.md` and fill in the stubs, so you watch it work. When that tool is not on the computer, the prompt goes on the clipboard, for any other AI coding tool. A workspace that is not in git gets a warning first: what the tool changes cannot easily be undone.
- **Run tests, and open the workspace in the Studio.** **Run tests** compiles the test program with DataFlex's df-cli (in a DataFlex 25 or earlier workspace, with that release's `DfCompConsole.exe`), runs its tests with no window, and shows how many passed - and each failure's message - above the report. While the tests run, a small window shows which test runs and for how long; when one test has run for a minute, it says that the test may be waiting for an answer in a message box, or be stuck in a loop (this needs RDC DFUnit 0.1.6 or later in the test program - with an earlier DFUnit the window shows only how long the run has taken). To stop the run, click the cross in the upper right corner of that window: the compile or the test program ends at once, and the run has no results. When the test program stops on an error message that cannot be seen on the screen, it is ended after a few seconds, and the results show the text of that message. A test run still going after 30 minutes is ended, and the results name the test it was at; then it analyzes again, so the methods the tests now call drop off the list. Tests that DFUnit runs only when asked for - a test group such as database tests - run too when chosen under **4. Run tests** (see [Tests that run only when asked for](#tests-that-run-only-when-asked-for)), and the results say how many of them ran. **Open in Studio** opens the workspace in the DataFlex 26 Studio to run the tests in its debugger - a workspace of an earlier release in that release's Studio, as the DataFlex 26 Studio would rewrite its workspace file.
- **Progress.** After each **4. Run tests** the builder saves how many tests ran and failed, and how many methods have a test. From the second day on, the report shows the last test run of each day, so you see how the numbers change.
- **When a test fails.** A failing test means either the test is wrong, or it found a bug in the code. Each failure in the report shows its test file and line. Step 3 becomes **Check failing tests...**: the AI tool fixes a test that is wrong, and marks one that shows a bug with a `// Shows a bug: <why>` comment above it. From then on the Output Info lists it under **Found bugs**, with the reason, and it passes by itself once the code is fixed. **Found bugs...** shows each one in a window of its own: its file and line, the bug, how it fails and the test's code, with a button that shows its file in Windows Explorer.
- **More tests where they are thin.** A method a test calls drops off the list, even when it has ten `If`s and its one test takes one way through it. The report lists the tested methods with many branches and few tests: more `If`, `Case` and loop branches than tests that call the method by name, themselves or through a helper in their test file - counted, not measured. When every test passes, step 3 becomes **Add more tests...**: the AI tool adds a test for each way through them that no test takes yet - the 10 with the most untried at a time, beside the tests they have. A method leaves the list once more tests call it, or once two rounds that added tests for others added none for it: its tests try what is worth trying. `MoreTestsDone.txt` names them; delete a line there to have step 3 go through that method once more.
- **Methods no unit test can run.** A method that opens a dialog or a message box, starts another program, or is a whole run of the program gets no test. The AI tool deletes its stub and writes its name and why into `NotUnitTested.txt` in the tests' folder - or you do. The builder leaves those methods off its lists and writes no stub for them; **Show methods...** lists them, with why, under **Not unit tested**.
- **Stubs the AI tool left.** A stub the AI tool cannot fill in - it needs a change in the code under test, which the AI tool is told not to make - stays as it is, with a `// Left: <why>` line above it. **3. Fill in stubs** no longer counts such a stub, so the AI tool is not started on the same stubs again. **Stubs left...** shows them, each with its reason, and you decide for one or several at a time: **No test...** lists their methods in `NotUnitTested.txt` with that reason and deletes the stubs, and **Try with the AI tool again** is for after you have changed the code under test - the next **3. Fill in stubs** has the AI tool try them again.

## Requirements

- Windows, 64-bit, with DataFlex 26 installed.
- **Set up test program** works in a DataFlex 26 workspace (a `.sws` file in JSON), and in one of a release DFUnit has a library file for - 19.1, 20.1, 23.0, 24.0 or 25.0 (an INI `.sws`). In such an older workspace DFUnit becomes a library: git clones it into `Libraries\DFUnit`, the `.sws` names it and the test program, and `Programs\Config.ws` gets the `UnitTests` folder among its source folders - each old file kept as a `.bak`. Compiling the tests there needs that DataFlex release installed. Analyze and Write test stubs work on any workspace.
- To fill in the stubs with an AI tool: one of the command-line AI coding tools above, installed and signed in. Without one, fill them in by hand, or paste the copied instruction into any AI tool.
- To compile the tests: RDC DFUnit ([NilsSve/Library-DFUnit](https://github.com/NilsSve/Library-DFUnit)) 0.1.3 or later in the workspace - Set up test program can install it, as 0.1.7: a stub not filled in yet is then skipped, not failed. Installing it needs DataFlex's `df-cli.exe` (in DataFlex 26's `Bin64` folder) and, the first time, internet access to GitHub; without `df-cli`, DFUnit is named in the workspace file and the Studio installs it when it opens the workspace. In an older workspace it needs git and internet access to GitHub; without git, you are told where to unpack it.

## Where the files go

In the workspace you choose - `<workspace>` is the folder of its `.sws` file:

| What | Where |
| --- | --- |
| The report and the test stubs (Write test stubs) | `<workspace>\DFUnitTests\` - `TestCoverageReport.txt`, with `AGENTS.md` and `CLAUDE.md`; the stubs, `o<File>-Tests.pkg` (`o<File>-MoreTests.pkg` when the workspace has a file of that name already), in its `Stubs` folder. A workspace that keeps its tests there gets its filled-in test files in `DFUnitTests\` too |
| The builder's records of the workspace | `<workspace>\DFUnitTests\` - `StubsWritten.txt` (the methods given a stub), `MoreTestsDone.txt` (the methods Add more tests has had), `NotUnitTested.txt` (the methods no unit test can run, and why), `TestHistory.txt` (the last test run of each day) and `DFUnitTestBuilder.json` (the workspace's choices under the buttons). They can go into git with the workspace |
| Your own settings | `Data\Settings.json` in the builder's own workspace (not in git) - the workspaces used last, the AI tool, the theme, how long the last runs took. Up to 1.3.0 these and the workspace's choices were in the registry, and after that this file was in `%APPDATA%\RDC Tools International\DFUnit Test Builder`; they move once |
| The test program (Set up test program) | `<workspace>\DFUnitTests\` - `UnitTests.src`, `UnitTests.cfg`, `UnitTests64.exe.manifest`, the root fixture `oUnit_Tests.pkg` and the stubs, with `AGENTS.md` and `CLAUDE.md` |
| The old workspace file | `<workspace>\<name>.sws.bak` (`.bak2`, `.bak3`... when there is one already) |
| DFUnit, installed | `<workspace>\DfPkg\NilsSve_RDC_DFUnit_Library-<version>\` - the source of the NilsSve/Library-DFUnit package. The `DfPkg` folder belongs to DataFlex's package manager: don't change files in it. DFUnit's package also puts `SetupUnitTests.bat` and `SetupUnitTests.ps1` into `<workspace>` |
| The compiled test program and its coverage file | `<workspace>\Programs\` - `UnitTests64.exe`, and `UnitTests.coverage.txt` when run with `--coverage` |

`AGENTS.md` and `CLAUDE.md` are written again at each run. One that DFUnitTestBuilder did not write is never replaced.

Installing DFUnit also updates the package manager's own files, `<name>.sws.lock` and `Programs\Config.ws`. When the workspace keeps its `Config.ws` in another folder, `Programs` gets a copy of it: the test program needs one in its own folder. No other file of the workspace is changed, and no source file at all.

## Download

From the [Releases](https://github.com/NilsSve/DFUnitTestBuilder/releases) page: unzip it into a folder of its own, and start `Programs\DFUnitTestBuilder64.exe`.

## Using it

F1 opens the help page in your web browser.

The buttons are numbered in the order you use them, and the **Next:** line under them always says what to do now. Each step's one choice shows under its button, once it matters - before the first analysis there are none. Until then, the report area shows how it works.

1. Choose the workspace - the list has the ten analyzed last, and **Browse...** finds another `.sws` file - and click **1. Analyze**. The report also names the tests that are switched off - no `{ Published = True }`, so DFUnit does not run them - each with the comment above it. A `DFUnitTestBuilder` folder left from version 1.2 and earlier is offered for removal, to the Recycle Bin, once, when nothing in it is needed: each stub in it not filled in, or its tests among the workspace's tests.
2. Choose how many new stubs to write each time, under button 2 - after Analyze it offers only what the workspace has - and click **2. Set up test program...** - for a workspace without unit tests. A workspace that has a test program gets **2. Write test stubs** there instead: stubs for its next riskiest methods, in `DFUnitTests\Stubs`. **4. Run tests** moves each filled-in stub up into `DFUnitTests` and adds its `Use` line to the root fixture - or, if you chose to copy them by hand, copy the ones you want into the test program's folder and add a `Use` line for each new file to its root fixture.
3. Fill in each TODO - choose the AI coding tool under **3. Fill in stubs...** once, and click it; or fill them in by hand. When a test fails, this step is **Check failing tests...**; when every test passes, **Add more tests...** - for the tested methods with many branches and few tests. While the AI tool works, the **Next:** line says so. When it is done, `AGENTS.md` has it write its summary into `AIDone.txt` beside it: DFUnitTestBuilder watches for that file, puts the summary at the top of the report, and the **Next:** line says the tool has finished - go on with step 4. If you close the AI tool's window first, the **Next:** line says that instead.
4. Click **4. Run tests**: it compiles the test program, runs it - with `--coverage` when the test program records it; a test program that does not (one written before the builder, say) is offered the line that makes it, once - shows the results, and analyzes again - the methods your tests call drop off the list. To step through a failing test, click **Open in Studio**. It first checks that the libraries the workspace file names are there: a copy of a workspace needs them beside it, as the original has them, or the Studio cannot load it.

After Set up test program, close the workspace in the Studio and open it again: the Studio reads the workspace file only when it opens it.

## Without a window

```
DFUnitTestBuilder64.exe /batch <workspace.sws> [/stubs N|All] [/out <folder>]
DFUnitTestBuilder64.exe /batch <workspace.sws> /program [/stubs N|All]
DFUnitTestBuilder64.exe /batch <workspace.sws> /run
```

The first writes the report - and the stubs for the N riskiest methods, with `/stubs` - into `<workspace>\DFUnitTests\` (the stubs into its `Stubs` folder), or into the `/out` folder. The second sets up a test program (20 stubs when `/stubs` does not say), and installs DFUnit when the workspace does not have it. With the stubs come `AGENTS.md` and `CLAUDE.md`, and the console ends with the prompt to give an AI coding tool. The third compiles the workspace's test program and runs its tests, and changes no source file: it shows the results, and the exit code says how the tests went. What the program did is written to the console it was started from, or - as UTF-8 text - to a file: `DFUnitTestBuilder64.exe /batch MyApp.sws > run.txt`. No window opens.

| Exit code | Means |
| --- | --- |
| 0 | done; with `/run`: no test failed |
| 1 | the workspace could not be read |
| 2 | the files could not be written |
| 3 | the command line is wrong - a word the program does not know, such as `/stub` for `/stubs`, counts too |
| 4 | `/program`: no test program was set up - the console says why (one is there already, say) |
| 5 | `/program`: set up, but DFUnit could not be installed |
| 6 | `/run`: a test failed - a found bug and a stub not filled in count too |
| 7 | `/run`: the test program does not compile |
| 8 | `/run`: no results - there is no test program or no test, or the run was ended before it had finished |

## The test program it writes

`UnitTests.src` runs from the workspace's `Programs` folder:

```
UnitTests64.exe                                  the test-runner window
UnitTests64.exe -c                               on the console: exit code 0 when all tests passed
UnitTests64.exe -c -o results.xml                the same, plus JUnit XML for a build server
UnitTests64.exe -c --coverage UnitTests.coverage.txt   also the methods the tests called
```

## Tests that run only when asked for

Some tests should not run every time: tests that need a copy of the database, say, or that take long. DFUnit (0.1.5 or later) can keep such tests in a **test group** that runs only when asked for. A fixture class makes one in its `Construct_Object`:

```
Class cDatabaseTestFixture is a cTestFixture
    Procedure Construct_Object
        Forward Send Construct_Object
        Set psTestGroup to "database"
        Set pbTestGroupOnRequest to True
    End_Procedure
End_Class
```

Every fixture object of that class is then left out of a usual run. The box **Tests to run:** under **4. Run tests** offers each such group it finds in the test program's folders - "Plus - database" - and **4. Run tests** then runs that group's tests too. The choice is saved per workspace.

Until the workspace has such a group, the box is greyed out and says why: **All tests (no test group to add)**, or **No test program yet**. Nothing in the window enables it - a fixture class like the one above does, at the next Analyze.

## Built with

- [DFUnit](https://github.com/NilsSve/Library-DFUnit) - the DataFlex unit test framework, which records the coverage.
- [DFSourceReader](https://github.com/NilsSve/Library-DFSourceReader) - reads DataFlex source: strings, comments, macro blocks and the rest.
- [RDCToolsLib](https://github.com/NilsSve/Library-RDCToolsLib), [RDCFlexTron](https://github.com/NilsSve/Library-RDCFlexTron) and [DFAbout](https://github.com/NilsSve/Library-DFAbout) - the window, the theme and the About page.

To build it yourself: open `DFUnitTestBuilder.sws` in the DataFlex 26 Studio - it installs these as packages - and compile `DFUnitTestBuilder.src`.

## Suggestions and bugs

On the [Issues](https://github.com/NilsSve/DFUnitTestBuilder/issues) page.

## Licence

[MIT](LICENSE) - free to use, change and share.

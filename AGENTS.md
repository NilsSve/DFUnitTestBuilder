# AGENTS.md

Guidance for AI coding tools (and people) working in this repository - and, in "Filling in the stubs", for one
filling in the test stubs it wrote for another workspace. `CLAUDE.md` imports this file; put shared
guidance here, not there.

## What this is

DFUnitTestBuilder is a DataFlex 26 Windows program (x64) by Nils Svedmyr, RDC Tools International. It reads a DataFlex
workspace, ranks the methods no unit test calls by risk, writes [DFUnit](https://github.com/NilsSve/Library-DFUnit)
test stubs for them, and can set up a DFUnit test program for a workspace that has none. It has a window and a
`/batch` mode. What it does for a user is in `README.md`; this file is about working on it.

## Filling in the stubs

This section is for an AI coding tool asked to fill in the test stubs DFUnitTestBuilder wrote for **another**
workspace - the one the user works on, not this repository. Since 1.1.0 the program writes these instructions into
that workspace too, beside the stubs: `AGENTS.md` (made by `AgentLines` in `cBuilderAgentFiles.pkg`, with that workspace's
methods and commands) and a `CLAUDE.md` that brings it in. Read that file first when it is there; change the two
together.

Where they are: after Set up test program, in `<workspace>\DFUnitTests\` (`o<File>-Tests.pkg`, already `Use`d by
`oUnit_Tests.pkg`); after Write test stubs, in `<workspace>\DFUnitTests\Stubs\`, with `TestCoverageReport.txt` in
`<workspace>\DFUnitTests\`. The report names each method's file and line, and why it is risky - read it first.

What a stub is: a `{ Published = True }` procedure that declares the method's parameters as locals, calls the method,
and fails with `Send Assert False "...: TODO ..."`. A class's method is called on an object the stub creates
(`Get Create (RefClass(...))`) and destroys; any other on `hoSubject`, which is 0 - and the stub returns early -
until it is pointed at the object that declares the method.

How to fill one in:

1. Read the method under test, and its callers, until you know what it is for. The stub cannot know that.
2. Replace the TODOs: real parameter values, the object to call, and an assertion of the **expected** result -
   `AssertIAreEqual`, `AssertSAreEqual`, `AssertNAreEqual`... (expected first), or the changed state for a procedure.
   Copy the procedure for each branch worth a test (`If`, `Case`, the edge values), each with its own name.
3. Set up what the method needs in the fixture's `Setup` and undo it in `TearDown`. Tests that change records run on
   a copy of the data, never the live database.
4. Never change the code under test to make a test pass. A test that shows a bug stays failing; report it.
5. Delete stubs not worth a test (`Construct_Object`, `End_Construct_Object`, event handlers the runtime sends).
6. Stubs in `<workspace>\DFUnitTests\Stubs\`: when the workspace keeps its tests in `DFUnitTests` (New stubs go:
   kept with the tests), the test program compiles them where they are, and Run tests moves each one up once it is
   filled in. Else copy the file into the test program's folder and add a `Use` line for it to `oUnit_Tests.pkg`.
7. Compile the test program and run it from `Programs\`: `UnitTests64.exe -c`. Every test either passes or fails for
   a reason you can name.

Adding more tests (step 3 when every test passes - `MoreTests`, `MorePrompt`): the generated `AGENTS.md` lists, under
"Methods that need more tests", the tested methods with many branches, few tests - two decisions or more,
and at least two of the ways through them (decisions + 1) more than the published tests that name them - in their own
code, or in a helper of their test file they call (`TestWords`). A test with a TODO is a stub and counts for nothing. Add one test per untried way, beside the method's tests now.

The test program's own rules (the order in `UnitTests.src`, its `.cfg` and manifest) are under "Things that bite"
below.

## Layout

| File (AppSrc\) | What it is |
| --- | --- |
| `cTestCoverage.pkg` | The pure core: finds the methods in source lines, measures them (lines, decisions, callers), ranks the untested ones, writes a test stub. No file I/O - the caller hands it the lines. |
| `cTestBuilder.pkg` | The engine's outermost class, and the one the rest of the program uses: `SetUpTestProgram`. It is built on the chain of classes below - one job each, one file each. |
| `BuilderConstants.h.pkg` | The engine's structs, constants and file names. |
| `BuilderBatch.pkg` | `/batch`, `/batch /program` and `/batch /run`: the command line (`BuilderReadArguments`), the output, the exit codes. |
| `cBuilderSteps.pkg` | What is known of the workspace shown, and what follows from it: which step is next, the buttons' captions, the Instructions line, the choices, what the AI tool is asked for. No window, no question - so it has tests. |
| `cBuilderAISession.pkg` | The AI tool step 3 started: while it works, when it ends, when another workspace shows by then, and when the builder was closed before it ended. No window, no question either. |
| `cBuilderSettings.pkg` | The settings: the user's (`Data\Settings.json`) and each workspace's. |
| `oTestBuilder.vw` | The window's one view: its controls, the questions it asks, and the steps - which call the classes above. |
| `Builder*Dialog.dg` | The windows Show methods, Found bugs, Stubs left and the result of Write test stubs. |
| `BuilderRunPanel.pkg` | The small window that shows while the program compiles, runs tests or analyzes. |
| `cBuilderDialog.pkg`, `cBuilderGrid.pkg`, `cBuilderWebControls.pkg` | The program's own dialog, list, field and combo classes. |
| `BuilderHelp.pkg` | F1 and the Help menu: opens `Help\DFUnitTestBuilder.html` in the web browser. |
| `BuilderTheme.pkg` | Light / Dark / Follow Windows (RDCFlexTron). |
| `DFUnitTestBuilder.src` | The program: the menu, toolbar and theme, then the view. `/batch` runs before any window is built. |
| `UnitTests.src` | This program's own DFUnit test program. Its tests are in `DFUnitTests\`: `oUnit_Tests.pkg` and the `o*-Tests.pkg` files. A new test file gets a `Use` line in `oUnit_Tests.pkg`. |

The engine's classes, from the lowest up. A class may call its own methods and those of the classes above it in this
table, never one further down:

| Class (AppSrc\, `<class>.pkg`) | Its job |
| --- | --- |
| `cBuilderFiles` | Reads and writes text, byte and record files. |
| `cBuilderRunner` | Runs a program hidden and ends it when it must (`RunShown`); finds git and the AI tools on the PATH. |
| `cBuilderWorkspace` | `ReadWorkspace`: a JSON or INI `.sws`, and the changes to it as text (`SwsChanged`). |
| `cBuilderDFUnit` | DFUnit's state in a workspace (`DFUnitState`) and its install by df-cli (`InstallPackages`, `EnsureDFUnit`). |
| `cBuilderTestProgram` | The test program's own files, its command lines and test groups, and the line that records coverage. |
| `cBuilderStubFiles` | The stubs still with a TODO, those an AI tool left, and the lists of methods that need no test. |
| `cBuilderMoreTests` | Which tested methods need more tests, and the record of the rounds. |
| `cBuilderAnalysis` | `Analyze`: reads the source files, and ranks the methods no test calls. |
| `cBuilderTestResults` | Reads DFUnit's results file, finds each failed test in its file, and says it in plain words. |
| `cBuilderHistory` | The record of test runs (`TestHistory.txt`), and the Progress lines made from it. |
| `cBuilderReport` | The report, the overview, and the lists of methods. |
| `cBuilderStubWriter` | `WriteStubs` and `SaveRun`: the stub files and the report file. |
| `cBuilderKeptTests` | A workspace that keeps its tests in `DFUnitTests`: filled-in stubs moved up, the root fixture's `Use` lines. |
| `cBuilderAITools` | The AI tools: their names, command lines, and the texts about one that still works. |
| `cBuilderAgentFiles` | `AGENTS.md` and `CLAUDE.md` for the AI tool (`AgentLines`), the prompts, and its summary (`AIDone.txt`). |
| `cBuilderDatabase` | The tests' own connections file, and trying it. |
| `cBuilderTestRunner` | `BuildTestProgram`, `RunTestProgram`, and `Filelist.cfg` copied before and put back after. |
| `cTestBuilder` | `SetUpTestProgram`. |
`Help\About.html` is compiled into the program as a resource (`res_AboutFile`): rebuild after editing it.
`Help\DFUnitTestBuilder.html` is the help page (F1), a file beside the program: change it with what the window does.
`Tools\Make-Release.ps1` makes the download zip.

Libraries, all installed as packages into `DfPkg\` by the Studio (or `df-cli config`) from `DFUnitTestBuilder.sws`:
DFUnit, DFSourceReader (source scanning, file I/O, `.sws` reading), RDCToolsLib, RDCFlexTron, DFAbout, vWin32fh.

## Building

- **The Studio**: open `DFUnitTestBuilder.sws` in DataFlex 26 and compile `DFUnitTestBuilder.src` or `UnitTests.src`.
  The Studio owns `Programs\`.
- **A check build from the command line** goes to a scratch folder, never to `Programs\`, and runs from a folder
  outside `AppSrc` (df-cli writes a scratch file into the current folder):

  ```
  df-cli build-file <ws>\AppSrc\DFUnitTestBuilder.src --workspace <ws>\DFUnitTestBuilder.sws
      --cfg <ws>\AppSrc\DFUnitTestBuilder.cfg --toolchain 26.0.0+windows-64 --output-dir <scratch> --rebuild
  ```

  Pass the **full** `--cfg` path, or the version info and the manifest are left out. Afterwards, touch the sources you
  edited (or restore `AppSrc\*.x64.dep` / `.prn`): df-cli refreshes those files, and the Studio then says "No changes
  detected" and skips its next compile.
- **Never copy a scratch-built exe into `Programs\`.** Its `.dbg` stays the old one, and the Studio's debugger then
  reports the debug file as corrupt.

## Testing

Build `UnitTests.src` and run it from its output folder, without a window:

```
UnitTests64.exe -c -o results.xml
```

Exit code 0 = all passed. A decision the window makes belongs in `cBuilderSteps` or `cBuilderAISession`, where a test can
reach it, not in `oTestBuilder.vw`. The tests that write files work in a temporary folder of their own and remove it. Before
handing work back: both programs compile, and the tests pass.

For a change to Set up test program or the stubs, also try it end to end on a **copy** of a real workspace (the
Order Entry example is a good one): `/batch <copy>\<name>.sws /program`, build the test program it wrote with df-cli,
and run it with `-c`. Never on someone's own workspace without asking.

## Things that bite

- **A method name is one message across all classes.** `cTestBuilder` once got a `StubCount` taking an array, but
  `cTestCoverage` already has `StubCount String sParameter`: the compiler checks a call against the first one it
  saw, and the array argument failed at run time with error 4381 (Illegal Datatype Conversion). Give a new method
  a name no other class uses - grep first.
- **A failed test is found by its displayed name.** DFUnit writes `Test_Tax` as "Test Tax" in results.xml, and the
  testcase's classname ends with the fixture object's name - or a description, with a space in it.
  `LocateFailures` turns the spaces back into underscores and looks for that procedure in that object. The
  `// Shows a bug:` mark counts only among the comments and meta-tags right above the procedure: a blank line ends
  the search.
- **Run tests reads `<name>.results.xml`, not the exit code or the console.** DFUnit's `-c` report goes straight
  to the console (it cannot be redirected), and its exit code -1 ("a test failed") is the same number as
  `CI_RDCRunToolFailedToStart`. `RunTestProgram` deletes the old results file first, so a run that writes none is
  not read as this one. The Studio is started by `Studio.exe "-x<sws>"`, never by opening the `.sws`: that file type
  can be set to an older DataFlex's Studio.
- **The test program it writes**: `oApplication` must come before the `Use` lines of the code under test (a data
  dictionary opens its table as it is used - error 74 otherwise). `UnitTests.cfg` sets `Platform=x64`,
  `64BitSuffix=64` and `BuildManifestFile=0` with a fixed `UnitTests64.exe.manifest` beside it: df-cli never writes a
  manifest, whatever `BuildManifestFile` says - it embeds the file it finds on the source path (a library's `AppSrc`
  included) and fails without one; `BuildManifestFile=0` only keeps the Studio from writing its own.
  A stub for a method outside a class must never send to object 0.
- **The `AGENTS.md` it writes** is read by a tool that runs its commands as they stand: no `\` before a closing quote
  (on a Windows command line `\"` is a quote character), and `.\UnitTests64.exe` - Claude Code's shells, and
  PowerShell, do not run a program from the current folder by its bare name. Only a file whose first line is
  `CS_BuilderAgentsMark` is ever replaced. Claude Code is started in a console window (`cmd /k`), never in the
  background: it asks before each change, and the user answers there.
- **`/batch` exit codes are a contract** (build servers read them): 0 done, 1 workspace not read, 2 not written,
  3 bad command line (also a word the program does not know), 4 `/program` not set up, 5 set up but DFUnit not installed,
  and for `/run` 6 a test failed, 7 does not compile, 8 no results. Add, don't renumber.
  Its output goes to the console, or - as UTF-8 - to the file or program it is sent to (`> run.txt`).
- **Icons**: `Set Icon` / `psImage` find an image at run time only on the workspace's `Bitmaps` path, never in
  `DfPkg\`. The program's own icon is `Bitmaps\UnitTesting.ico`.
- **`DfPkg\` is the package manager's**: its files are hard links into a cache shared by every workspace on the
  machine. Never edit them; change the library in its own repository and move the version in the `.sws`.
- **DataFlex compiles top to bottom**: a function used in an expression must be defined above it in the class.
  A call to an object that does not have the method compiles, when any class of the program has one of that name: it
  fails only when it runs (`Step2Caption(Self)` in the view, for `Step2Caption(oSteps)`).
  `iExit` is a reserved word.
- After a change to the `.sws`, the Studio needs the workspace closed and opened again.

## House rules

- Source files (`.src`, `.pkg`, `.vw`, `.cfg`) keep **CRLF** line endings. A source file the DataFlex 26 Studio has
  saved starts with the UTF-8 byte order mark it writes: commit it with the mark (2026-12-13). A new source file
  starts with the mark too. Markdown files are LF, without a mark.
- Comments and every text a user sees: plain words, whole sentences.
- Every source file starts with the header block (`$Module type`, `$Module name`, `$Author`, `Created`, `Description`).
- No one-letter variable names (`tBuilderResult R`, `Integer i`): at least two or three characters that say what
  it holds - `Analysis`, `Failure`, `iItem`.
- No customer names, server names or passwords anywhere - the repository is public.
- Commit and push only when the maintainer asks. Read the whole diff before committing.

## Releasing

1. Set the version in `AppSrc\DFUnitTestBuilder.cfg` (`VersionMajor` / `Minor` / `Release`), compile, commit.
2. `powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Make-Release.ps1 -Version x.y.z -OutFolder <folder>` -
   it builds into TEMP, keeps the Studio's build files, and zips the program with what it needs to run.
3. Unzip it to a clean folder and try it: the window, `/batch`, `/batch /program`.
4. Tag `x.y.z`, push the tag, and create the GitHub release as a **draft** with the zip, for the maintainer to read
   and publish. Notes: "New in x.y.z", the biggest visible change first.

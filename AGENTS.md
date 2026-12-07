# AGENTS.md

Guidance for AI coding tools (and people) working in this repository. `CLAUDE.md` imports this file; put shared
guidance here, not there.

## What this is

DFUnitTestBuilder is a DataFlex 26 Windows program (x64) by Nils Svedmyr, RDC Tools International. It reads a DataFlex
workspace, ranks the methods no unit test calls by risk, writes [DFUnit](https://github.com/NilsSve/Library-DFUnit)
test stubs for them, and can set up a DFUnit test program for a workspace that has none. It has a window and a
`/batch` mode. What it does for a user is in `README.md`; this file is about working on it.

## Layout

| File (AppSrc\) | What it is |
| --- | --- |
| `cTestCoverage.pkg` | The pure core: finds the methods in source lines, measures them (lines, decisions, callers), ranks the untested ones, writes a test stub. No file I/O - the caller hands it the lines. |
| `cTestBuilder.pkg` | The engine: reads a workspace (`ReadWorkspace`, JSON or INI `.sws`), `Analyze`, the report, `WriteStubs`, and `SetUpTestProgram` - the test program's files, the `.sws` change (`SwsChanged`, with a `.bak`), DFUnit's state (`DFUnitState`) and its install by df-cli (`InstallPackages`, `EnsureDFUnit`). |
| `BuilderBatch.pkg` | `/batch` and `/batch /program`: the command line, the console, the exit codes. |
| `oTestBuilder.vw` | The window's one view: Analyze, Write test stubs, Set up test program, and their questions. |
| `BuilderTheme.pkg` | Light / Dark / Follow Windows (RDCFlexTron). |
| `DFUnitTestBuilder.src` | The program: the menu, toolbar and theme, then the view. `/batch` runs before any window is built. |
| `UnitTests.src`, `oUnit_Tests.pkg`, `o*-Tests.pkg` | This program's own DFUnit tests. A new test file gets a `Use` line in `oUnit_Tests.pkg`. |

`Help\About.html` is compiled into the program as a resource (`res_AboutFile`): rebuild after editing it.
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

Exit code 0 = all passed. The tests that write files work in a temporary folder of their own and remove it. Before
handing work back: both programs compile, and the tests pass.

For a change to Set up test program or the stubs, also try it end to end on a **copy** of a real workspace (the
Order Entry example is a good one): `/batch <copy>\<name>.sws /program`, build the test program it wrote with df-cli,
and run it with `-c`. Never on someone's own workspace without asking.

## Things that bite

- **The test program it writes**: `oApplication` must come before the `Use` lines of the code under test (a data
  dictionary opens its table as it is used - error 74 otherwise). `UnitTests.cfg` sets `Platform=x64`,
  `64BitSuffix=64` and `BuildManifestFile=0` with a fixed `UnitTests64.exe.manifest` beside it: df-cli writes no
  manifest, so a written one fails a build server. A stub for a method outside a class must never send to object 0.
- **`/batch` exit codes are a contract** (build servers read them): 0 done, 1 workspace not read, 2 not written,
  3 bad command line, 4 `/program` not set up, 5 set up but DFUnit not installed. Add, don't renumber.
- **Icons**: `Set Icon` / `psImage` find an image at run time only on the workspace's `Bitmaps` path, never in
  `DfPkg\`. The program's own icon is `Bitmaps\UnitTesting.ico`.
- **`DfPkg\` is the package manager's**: its files are hard links into a cache shared by every workspace on the
  machine. Never edit them; change the library in its own repository and move the version in the `.sws`.
- **DataFlex compiles top to bottom**: a function used in an expression must be defined above it in the class.
  `iExit` is a reserved word.
- After a change to the `.sws`, the Studio needs the workspace closed and opened again.

## House rules

- Source files (`.src`, `.pkg`, `.vw`, `.cfg`) keep **CRLF** line endings; `DFUnitTestBuilder.src` keeps its BOM.
  Markdown files are LF.
- Comments and every text a user sees: plain words, whole sentences.
- No customer names, server names or passwords anywhere - the repository is public.
- Commit and push only when the maintainer asks. Read the whole diff before committing.

## Releasing

1. Set the version in `AppSrc\DFUnitTestBuilder.cfg` (`VersionMajor` / `Minor` / `Release`), compile, commit.
2. `powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Make-Release.ps1 -Version x.y.z -OutFolder <folder>` -
   it builds into TEMP, keeps the Studio's build files, and zips the program with what it needs to run.
3. Unzip it to a clean folder and try it: the window, `/batch`, `/batch /program`.
4. Tag `x.y.z`, push the tag, and create the GitHub release as a **draft** with the zip, for the maintainer to read
   and publish. Notes: "New in x.y.z", the biggest visible change first.

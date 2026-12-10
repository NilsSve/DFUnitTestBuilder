// oTestBuilder.vw - DFUnitTestBuilder's one page: pick a workspace, Analyze it, read the report, and write test stubs
// for its riskiest methods.
//
// The four steps are numbered on the buttons, 1. Analyze to 4. Run tests, and the Next line under them says what to
// do now; until the first analysis the report shows how it works. Step 2 is Set up test program for a workspace
// without one, else Write test stubs.
//
// Analyze reads the workspace and shows an overview below, and under it one list of methods at a time in a grid -
// the List combo picks it; nothing is written. Write test stubs writes the whole report
// and the stubs into the workspace's DFUnitTestBuilder folder - the last run's files there go to the Recycle Bin
// first - and changes no source file; the folder shows under the buttons, and Open shows it in Explorer. The combo says how many of the
// riskiest methods are named first in the report and get a stub. Set up test program gives a workspace without a
// DFUnit test program one, ready to build, after a Yes: it changes the workspace file. Both write AGENTS.md beside the
// stubs, and Fill in with Claude Code starts Claude Code on them, after a Yes. The last workspace is remembered.
Use cRDCView.pkg
Use cRDCForm.pkg
Use cRDCButton.pkg
Use cRDCComboForm.pkg
Use cTextEdit.pkg
Use cCJGrid.pkg
Use cCJGridColumn.pkg
Use cvFileDialogs.pkg               // vSelect_File (vWin32fh)
Use BuilderTheme.pkg                // BuilderDarkView, FTInfoBox
Use cTestBuilder.pkg

Define CS_BuilderSettings  for "Settings"
Define CS_BuilderWorkspace for "Workspace"

Activate_View Activate_oTestBuilder for oTestBuilder
Object oTestBuilder is a cRDCView
    Set Size to 330 600
    Set Location to 2 2
    Set Label to "Test Builder"
    Set Border_Style to Border_Thick
    Set Maximize_Icon to True
    Set pbAutoActivate to True
    Set Icon to "UnitTestBuilder.ico"

    // The last analysis, and the .sws it was made of ("" = none yet)
    Property tBuilderResult pResult
    Property String psAnalyzed ""
    // The last Run tests' results, shown above the report until another workspace is analyzed
    Property String[] pasTestResults
    // True when the workspace has a test program to compile - Run tests is enabled only then
    Property Boolean pbHasTestProgram False
    // For the Next line: the stubs still with a TODO (-1 = not known: set up since the last analysis), the last
    // Run tests' failed tests (-1 = none run yet, -2 = the tests did not run), and the folder Write test stubs wrote
    // into since the last analysis ("" = none)
    Property Integer piPendingStubs 0
    Property Integer piLastFailed -1
    // The last Run tests' known bugs: failing tests marked // Shows a bug: - not counted in piLastFailed
    Property Integer piKnownBugs 0
    Property String psStubsWritten ""
    // True while RefreshTopChoices refills 'Stubs to write:' - its OnChange then saves nothing
    Property Boolean pbFillingTop False

    Object oBuilder is a cTestBuilder
    End_Object

    // ---- The steps ------------------------------------------------------------------------------------------------

    // How many methods the combo asks for: a number, or all the methods worth a test.
    Function TopWanted Returns Integer
        tBuilderResult Analysis
        String sValue
        Get Value of oTop_cf to sValue
        If (Left(Trim(sValue), 3) = "All") Begin
            Get pResult to Analysis
            Function_Return (SizeOfArray(Analysis.aRisk))
        End
        Function_Return (Integer(Left(Trim(sValue), (Pos(" ", Trim(sValue) + " ") - 1))))
    End_Function

    // True when step 3 is Add more tests: the last Run tests had no failure to check, no stub has a TODO, no
    // stubs wait to be copied in, and some tested methods decide more than their tests try (aMore).
    Function IsMoreTestsStep Returns Boolean
        tBuilderResult Analysis
        Get pResult to Analysis
        Function_Return (pbHasTestProgram(Self) and piLastFailed(Self) = 0 and piPendingStubs(Self) = 0 and psStubsWritten(Self) = "" and SizeOfArray(Analysis.aMore) > 0)
    End_Function

    // The list the List combo names: CB_ListTestFirst, CB_ListMoreTests or CB_ListHardToTest
    Function ListWanted Returns Integer
        String sValue
        Get Value of oList_cf to sValue
        If (Left(sValue, 4) = "Need") Begin
            Function_Return CB_ListMoreTests
        End
        If (Left(sValue, 4) = "Hard") Begin
            Function_Return CB_ListHardToTest
        End
        Function_Return CB_ListTestFirst
    End_Function

    // The grid shows the list the List combo names, from the last analysis
    Procedure ShowList
        tBuilderResult Analysis
        tBuilderListRow[] aRows
        If (psAnalyzed(Self) <> "") Begin
            Get pResult to Analysis
            Get ListRows of oBuilder Analysis (ListWanted(Self)) (TopWanted(Self)) to aRows
        End
        Send LoadRows of oMethods_grd aRows
    End_Procedure

    // The overview above the grid - after the last Run tests' results - and the list in the grid
    Procedure ShowReport
        tBuilderResult Analysis
        String[] asLines asTests
        Get pResult to Analysis
        Get OverviewLines of oBuilder Analysis (TopWanted(Self)) to asLines
        Get pasTestResults to asTests
        If (SizeOfArray(asTests) > 0) Begin
            Move "" to asTests[SizeOfArray(asTests)]
            Move (AppendArray(asTests, asLines)) to asLines
        End
        Set Value of oReport_edt to (StrJoinFromArray(asLines, (Character(13) + Character(10))))
        Send ShowList
    End_Procedure

    // The workspace in the field, analyzed; False when there is none or it could not be read (the report says why).
    Function AnalyzeWorkspace Returns Boolean
        tBuilderWorkspace WS
        tBuilderResult Analysis
        String[] asNone
        String sSws
        Integer iSeconds
        DateTime dtStart

        Get Value of oWorkspace_fm to sSws
        Move (Trim(sSws)) to sSws
        If (sSws = "") Begin
            Send FTInfoBox "Choose a workspace first: the .sws file of the workspace to analyze." "Analyze"
            Function_Return False
        End
        // The run panel shows the files read, and how long it took the last time (saved per workspace)
        Get ReadInteger of ghoApplication CS_BuilderSettings ("AnalyzeSeconds " + sSws) 0 to iSeconds
        Send ShowRunStep of oBuilderRunPanel "Analyze" ("Analyzing " + Right(sSws, (Length(sSws) - RightPos("\", sSws))) + "...") ;
            (If((iSeconds > 0), ("The last time it took " + String(iSeconds) + " s"), ""))
        Set phoRunPanel of oBuilder to oBuilderRunPanel
        Send Cursor_Wait of Cursor_Control
        Move (CurrentDateTime()) to dtStart
        Get ReadWorkspace of oBuilder sSws to WS
        Get Analyze of oBuilder WS to Analysis
        If (WS.sError = "") Begin
            Send WriteInteger of ghoApplication CS_BuilderSettings ("AnalyzeSeconds " + sSws) (SpanTotalSeconds(CurrentDateTime() - dtStart))
        End
        Set phoRunPanel of oBuilder to 0
        Send Cursor_Ready of Cursor_Control
        If (sSws <> psAnalyzed(Self)) Begin
            Set pasTestResults to asNone
            Set piLastFailed to -1
            Set piKnownBugs to 0
        End
        Set pResult to Analysis
        Set psAnalyzed to sSws
        Send RefreshTopChoices
        Send RefreshListChoices
        // Run tests needs a test program to compile: Set up test program writes one
        Set pbHasTestProgram to (WS.sError = "" and ExistingTestProgram(oBuilder, Analysis) <> "")
        Set piPendingStubs to (SizeOfArray(PendingStubNames(oBuilder, Analysis.asFiles)))
        Set psStubsWritten to ""
        // Where Write test stubs writes, known from the analysis on
        If (WS.sError = "") Begin
            Set Value of oOutput_fm to (StubFolder(oBuilder, WS.sHome))
        End
        Send RefreshKeepTests
        Send UpdateSteps
        Send ShowReport
        // Closed once the report shows: it takes a moment too
        Send Stop_StatusPanel of oBuilderRunPanel
        If (WS.sError <> "") Begin
            Function_Return False
        End
        Send WriteString of ghoApplication CS_BuilderSettings CS_BuilderWorkspace sSws
        Function_Return True
    End_Function

    Procedure WriteTestStubs
        tBuilderResult Analysis
        String[] asLog
        String sSws sFolder sProgram sKept sRoot
        Integer iTop iAdded iPromoted
        Boolean bOk bKeep bMoved

        Get Value of oWorkspace_fm to sSws
        If ((Trim(sSws) <> psAnalyzed(Self)) or (psAnalyzed(Self) = "")) Begin
            If (AnalyzeWorkspace(Self) = False) Begin
                Procedure_Return
            End
        End
        Get pResult to Analysis
        If (Analysis.WS.sError <> "") Begin
            Procedure_Return
        End
        If (SizeOfArray(Analysis.aRisk) = 0) Begin
            Send FTInfoBox "Every method worth a test is called by a test already: there is nothing to write a stub for." "Write test stubs"
            Procedure_Return
        End
        Get StubFolder of oBuilder Analysis.WS.sHome to sFolder
        // A workspace with a test program can keep its tests in the builder's folder - asked once (KeepTestsWanted)
        Get ExistingTestProgram of oBuilder Analysis to sProgram
        Move "" to sKept
        Move "" to sRoot
        If (sProgram <> "") Begin
            Get RootFixtureFile of oBuilder Analysis sProgram to sRoot
            If (sRoot <> "") Begin
                Get KeepTestsWanted Analysis sRoot to bKeep
                If (bKeep) Begin
                    Get KeptTestsFolder of oBuilder Analysis.WS.sHome to sKept
                End
            End
        End
        // Kept tests: DFUnitTests and its Stubs folder among the workspace's source folders; the tests it had before
        // moved there (asked once); the stubs filled in since the last run moved up
        If (sKept <> "") Begin
            Get AddKeptTestsToSws of oBuilder Analysis.WS (&asLog) to bOk
            If (bOk = False) Begin
                Send ShowBuilderResult of oBuilderResultDialog "Write test stubs" (StrJoinFromArray(asLog, (Character(13) + Character(10))))
                Procedure_Return
            End
            Get MoveExistingTests Analysis sProgram sRoot (&asLog) to bMoved
            If (bMoved) Begin
                // the files are elsewhere now, and the workspace file names the new folders
                Set psAnalyzed to ""
                If (AnalyzeWorkspace(Self) = False) Begin
                    Procedure_Return
                End
                Get pResult to Analysis
            End
            Get PromoteFilledStubs of oBuilder Analysis sRoot (&asLog) to iPromoted
        End
        Set psKeptTestsFolder of oBuilder to sKept
        // The run panel shows the stubs written: hundreds of them take a while
        Get TopCount of oBuilder Analysis (TopWanted(Self)) to iTop
        Send ShowRunStep of oBuilderRunPanel "Write test stubs" ("Writing the stubs of the " + String(iTop) + " riskiest methods...") sFolder
        Set phoRunPanel of oBuilder to oBuilderRunPanel
        Send Cursor_Wait of Cursor_Control
        // The last run's stubs are cleared - unless the test program compiles them (KeepsTests)
        Get SaveRun of oBuilder Analysis (TopWanted(Self)) True sFolder (sKept = "" and KeepsTests(oBuilder, Analysis.WS) = False) (&asLog) to bOk
        If (bOk) Begin
            Send ShowRunProgress of oBuilderRunPanel 0 1000 ("Writing " + CS_BuilderAgentsFile)
            Get WriteAgentFiles of oBuilder Analysis (TopWanted(Self)) sFolder sProgram (&asLog) to bOk
        End
        // Kept tests: a Use line in the root fixture for each test file the test program can compile
        If (bOk and sKept <> "") Begin
            Get AddKeptUsesToRoot of oBuilder sRoot (NewStubsFolder(oBuilder, Analysis.WS.sHome)) sProgram (&asLog) to iAdded
            Get AddKeptUsesToRoot of oBuilder sRoot sKept sProgram (&asLog) to iAdded
        End
        Set psKeptTestsFolder of oBuilder to ""
        Set phoRunPanel of oBuilder to 0
        Send Stop_StatusPanel of oBuilderRunPanel
        Send Cursor_Ready of Cursor_Control
        Set Value of oOutput_fm to (If((sKept <> ""), sKept, sFolder))
        // Kept tests are in the test program already: nothing to copy in - the stubs wait to be filled in
        If (bOk and sKept <> "") Begin
            Set piPendingStubs to -1
        End
        Else If (bOk) Begin
            Set psStubsWritten to sFolder
        End
        // A window to resize: a run for every method writes a line for each of hundreds of files
        Send ShowBuilderResult of oBuilderResultDialog "Write test stubs" (StrJoinFromArray(asLog, (Character(13) + Character(10))) + Character(13) + Character(10) + Character(13) + Character(10) + "Folder: " + If((sKept <> ""), sKept, sFolder))
    End_Procedure

    // The test program sProgram compiled and its tests run, the run panel showing sStep; aFailures gets the failed
    // tests (LastRunFailures) and iTests how many ran. False when it did not compile, or ran without results.
    Function CompileAndRunTests tBuilderResult Analysis String sProgram String sStep String[] ByRef asLog tBuilderTestFailure[] ByRef aFailures Integer ByRef iTests Returns Boolean
        String sResults
        Boolean bOk

        Set piExpectedBuildSeconds of oBuilder to (ReadInteger(ghoApplication, CS_BuilderSettings, ("BuildSeconds " + sProgram), 0))
        Set piExpectedTestSeconds  of oBuilder to (ReadInteger(ghoApplication, CS_BuilderSettings, ("TestSeconds " + sProgram), 0))
        Set phoRunPanel of oBuilder to oBuilderRunPanel
        Send ShowRunStep of oBuilderRunPanel sStep ("Compiling the test program, " + TestProgramExe(oBuilder, sProgram) + " (df-cli)...") ""
        Get BuildTestProgram of oBuilder Analysis sProgram (&asLog) to bOk
        Move "" to sResults
        If (bOk) Begin
            Send ShowRunStep of oBuilderRunPanel sStep ("Running the tests of " + TestProgramExe(oBuilder, sProgram) + "...") ""
            Get RunTestProgram of oBuilder Analysis sProgram (&asLog) to sResults
        End
        Set phoRunPanel of oBuilder to 0
        Send Stop_StatusPanel of oBuilderRunPanel
        If (sResults = "") Begin
            Function_Return False
        End
        Get LastRunFailures of oBuilder Analysis sProgram (&iTests) to aFailures
        Function_Return True
    End_Function

    // The workspace's test files outside DFUnitTests (TestFilesToMove) moved there, when the user wants it - asked
    // once per workspace, the answer saved. To check the move, the tests run before it and after it: when the test
    // program no longer compiles, every file is offered to go back; a file whose tests passed before and fail after
    // (NewlyFailingFiles) - a test that reads a file beside it, say - is offered to go back alone. True when files
    // were moved: the workspace is to be analyzed again.
    Function MoveExistingTests tBuilderResult Analysis String sProgram String sRoot String[] ByRef asLog Returns Boolean
        tBuilderTestFailure[] aBefore aAfter
        String[] asFiles asFrom asTo asBroken asNone
        String sCRLF sKey sList sKept
        Integer iSaved iAnswer iItem iTestsBefore iTestsAfter iMoved iBack
        Boolean bOk

        If (sProgram = "" or sRoot = "") Begin
            Function_Return False
        End
        Move ("MoveTests " + Analysis.WS.sSwsFile) to sKey
        Get ReadInteger of ghoApplication CS_BuilderSettings sKey 0 to iSaved
        If (iSaved <> 0) Begin
            Function_Return False
        End
        Get TestFilesToMove of oBuilder Analysis sRoot to asFiles
        If (SizeOfArray(asFiles) = 0) Begin
            Function_Return False
        End
        Move (Character(13) + Character(10)) to sCRLF
        Get KeptTestsFolder of oBuilder Analysis.WS.sHome to sKept
        Move "" to sList
        For iItem from 0 to (SizeOfArray(asFiles) - 1)
            If (iItem < 12) Begin
                Move (sList + "    " + asFiles[iItem] + sCRLF) to sList
            End
        Loop
        If (SizeOfArray(asFiles) > 12) Begin
            Move (sList + "    ... and " + String(SizeOfArray(asFiles) - 12) + " more" + sCRLF) to sList
        End
        Get FTYesNoBox ("Move the workspace's " + String(SizeOfArray(asFiles)) + " test file(s) into " + sKept + "?" + sCRLF + sCRLF + sList + sCRLF + ;
            "They keep working: a Use line finds a file through the workspace's source folders, and " + sKept + " is one now. The root fixture (" + sRoot + ") and the test program stay where they are." + sCRLF + sCRLF + ;
            "To check, the tests run before the move and after it. If the test program no longer compiles, you are asked to move every file back; a file whose tests passed before and fail after is offered to go back on its own." + sCRLF + sCRLF + ;
            "In a git repository, git shows each move as a rename once both sides are committed. Asked once for this workspace.") "Move the existing tests" MB_DEFBUTTON1 to iAnswer
        If (iAnswer <> MBR_Yes) Begin
            Send WriteInteger of ghoApplication CS_BuilderSettings sKey 2
            Function_Return False
        End

        // before: the tests as they are
        Send Cursor_Wait of Cursor_Control
        Get CompileAndRunTests Analysis sProgram "Before the move" (&asLog) (&aBefore) (&iTestsBefore) to bOk
        If (bOk = False) Begin
            Send Cursor_Ready of Cursor_Control
            Move "The test files were not moved: the test program does not compile or run now, so a move could not be checked. Make it run, then '2. Write test stubs' again - you are asked again." to asLog[SizeOfArray(asLog)]
            Function_Return False
        End
        Get MoveTestFiles of oBuilder asFiles Analysis.WS.sHome sRoot (&asFrom) (&asTo) (&asLog) to iMoved
        If (iMoved = 0) Begin
            Send Cursor_Ready of Cursor_Control
            Function_Return False
        End
        Send WriteInteger of ghoApplication CS_BuilderSettings sKey 1

        // after: the same tests, from their new folder
        Get CompileAndRunTests Analysis sProgram "After the move" (&asLog) (&aAfter) (&iTestsAfter) to bOk
        Send Cursor_Ready of Cursor_Control
        If (bOk = False) Begin
            Get FTYesNoBox ("After the move the test program does not compile or run (the log says why). Move every test file back to where it was?") "Move the existing tests" MB_DEFBUTTON1 to iAnswer
            If (iAnswer = MBR_Yes) Begin
                Get MoveTestFilesBack of oBuilder asFrom asTo asNone (&asLog) to iBack
                Send WriteInteger of ghoApplication CS_BuilderSettings sKey 0
            End
            Function_Return True
        End
        Get NewlyFailingFiles of oBuilder aBefore aAfter asTo to asBroken
        If (SizeOfArray(asBroken) > 0) Begin
            Move "" to sList
            For iItem from 0 to (SizeOfArray(asBroken) - 1)
                Move (sList + "    " + asBroken[iItem] + sCRLF) to sList
            Loop
            Get FTYesNoBox ("These test files have a test that passed before the move and fails after it:" + sCRLF + sCRLF + sList + sCRLF + ;
                "A test that reads a file beside it, say, no longer finds it. Move these back to where they were?") "Move the existing tests" MB_DEFBUTTON1 to iAnswer
            If (iAnswer = MBR_Yes) Begin
                Get MoveTestFilesBack of oBuilder asFrom asTo asBroken (&asLog) to iBack
            End
        End
        Else Begin
            Move ("The tests ran before and after the move: " + String(iTestsBefore) + " then " + String(iTestsAfter) + ", none failing that passed before.") to asLog[SizeOfArray(asLog)]
        End
        Function_Return True
    End_Function

    // The settings key of the analysed workspace's answer to KeepTestsWanted; "" before an analysis.
    Function KeepTestsKey Returns String
        tBuilderResult Analysis
        If (psAnalyzed(Self) = "") Begin
            Function_Return ""
        End
        Get pResult to Analysis
        If (Analysis.WS.sSwsFile = "") Begin
            Function_Return ""
        End
        Function_Return ("KeepTests " + Analysis.WS.sSwsFile)
    End_Function

    // The settings key of the analysed workspace's 'Stubs to write:' choice; "" before an analysis.
    Function TopKey Returns String
        tBuilderResult Analysis
        If (psAnalyzed(Self) = "") Begin
            Function_Return ""
        End
        Get pResult to Analysis
        If (Analysis.WS.sSwsFile = "") Begin
            Function_Return ""
        End
        Function_Return ("StubsToWrite " + Analysis.WS.sSwsFile)
    End_Function

    // New stubs go shows the analysed workspace's saved answer.
    Procedure RefreshKeepTests
        String sKey
        Integer iSaved
        Get KeepTestsKey to sKey
        Move 0 to iSaved
        If (sKey <> "") Begin
            Get ReadInteger of ghoApplication CS_BuilderSettings sKey 0 to iSaved
        End
        Set Value of oKeepTests_cf to (If((iSaved = 1), CS_BuilderKeepYes, If((iSaved = 2), CS_BuilderKeepNo, CS_BuilderKeepAsk)))
    End_Procedure

    // Whether the workspace of Analysis keeps its tests in the builder's folder (KeptTestsFolder): asked once per
    // workspace, the answer saved. Yes: the stubs are written to its Stubs folder and stay, both folders are added
    // to the workspace file, and the root fixture sRoot gets a Use line for each test file. No: the stubs go to the
    // Stubs folder, replaced at each run, to be copied into the test program by hand.
    Function KeepTestsWanted tBuilderResult Analysis String sRoot Returns Boolean
        String sCRLF sKey
        Integer iSaved iAnswer

        Get KeepTestsKey to sKey
        Get ReadInteger of ghoApplication CS_BuilderSettings sKey 0 to iSaved
        If (iSaved <> 0) Begin
            Function_Return (iSaved = 1)
        End
        Move (Character(13) + Character(10)) to sCRLF
        Get FTYesNoBox ("Keep the unit tests in " + KeptTestsFolder(oBuilder, Analysis.WS.sHome) + "?" + sCRLF + sCRLF + ;
            "Yes: every test file goes there. New stubs are written to " + NewStubsFolder(oBuilder, Analysis.WS.sHome) + " and stay - a new run never removes or replaces them. Once a stub file is filled in, Run tests moves it up, into the test file of the same name when there is one. Both folders are added to the workspace's source folders (" + Analysis.WS.sSwsFile + ", the old file kept beside it), and " + sRoot + " gets a Use line for each test file, so the test program runs them at once. You are asked next whether to move the tests the workspace has already." + sCRLF + sCRLF + ;
            "No: the stubs are written to " + NewStubsFolder(oBuilder, Analysis.WS.sHome) + ", replaced at each run, and you copy the ones you want into the test program yourself." + sCRLF + sCRLF + ;
            "The answer is kept for this workspace: change it under New stubs go.") "Write test stubs" MB_DEFBUTTON1 to iAnswer
        Send WriteInteger of ghoApplication CS_BuilderSettings sKey (If((iAnswer = MBR_Yes), 1, 2))
        Send RefreshKeepTests
        Function_Return (iAnswer = MBR_Yes)
    End_Function

    // Yes, when DFUnit - missing from the workspace as iState says (DFUnitState) - is to be installed now. sIntro
    // opens the question; sNo says, as a whole sentence, what happens on No. Each answer says what it does, step by
    // step. A package the workspace file names already, on a computer without df-cli, is not asked about: only the
    // Studio can install it, and it does so by itself.
    Function AskInstallDFUnit Integer iState String sIntro String sNo Returns Boolean
        String sCRLF sWhat sYes
        Integer iAnswer
        Boolean bDfCli

        Move (Character(13) + Character(10)) to sCRLF
        Move (DfCliFile(oBuilder) <> "") to bDfCli
        If (iState = CI_DFUnitNotInstalled and bDfCli = False) Begin
            Function_Return False
        End

        If (iState = CI_DFUnitNotInstalled) Begin
            Move "The workspace file names DFUnit, but DFUnit is not installed: the workspace's DfPkg folder does not have it." to sWhat
            Move ("Yes: DataFlex's df-cli installs DFUnit " + CS_BuilderDFUnitVersion + " into the workspace now.") to sYes
        End
        Else If (bDfCli) Begin
            Move "The workspace does not have DFUnit - neither as a library nor as a package." to sWhat
            Move ("Yes: DFUnit " + CS_BuilderDFUnitVersion + " is added to the workspace file, and DataFlex's df-cli installs it into the workspace now.") to sYes
        End
        Else Begin
            Move "The workspace does not have DFUnit - neither as a library nor as a package." to sWhat
            Move ("Yes: DFUnit " + CS_BuilderDFUnitVersion + " is added to the workspace file. It cannot be installed now - DataFlex's df-cli.exe is not on this computer - so the Studio installs it the next time it opens the workspace.") to sYes
        End
        If (bDfCli) Begin
            Move (sYes + " If this computer does not have DFUnit yet, df-cli downloads it from GitHub first. That can take a minute.") to sYes
        End

        Get FTYesNoBox (sIntro + sWhat + sCRLF + sCRLF + "Install DFUnit now?" + sCRLF + sCRLF + ;
            sYes + sCRLF + sCRLF + ;
            "No: " + sNo) "Install DFUnit" MB_DEFBUTTON1 to iAnswer
        Function_Return (iAnswer = MBR_Yes)
    End_Function

    // A DFUnit test program for the workspace, ready to build (cTestBuilder's SetUpTestProgram), after a Yes: it
    // changes the workspace file. DFUnit is installed too, after a Yes, when it is missing - also for a workspace that
    // has a test program already (EnsureDFUnit): one set up before DFUnit was installed, say.
    Procedure SetUpTestProgram
        tBuilderResult Analysis
        String[] asLog
        String sSws sFolder sCRLF sExisting sNo
        Integer iResult iAnswer iState
        Boolean bInstall bOk

        Move (Character(13) + Character(10)) to sCRLF
        Get Value of oWorkspace_fm to sSws
        If ((Trim(sSws) <> psAnalyzed(Self)) or (psAnalyzed(Self) = "")) Begin
            If (AnalyzeWorkspace(Self) = False) Begin
                Procedure_Return
            End
        End
        Get pResult to Analysis
        If (Analysis.WS.sError <> "") Begin
            Procedure_Return
        End
        Get DFUnitState of oBuilder Analysis to iState

        // A test program there already: nothing to set up - but DFUnit can still be missing
        Get ExistingTestProgram of oBuilder Analysis to sExisting
        If (sExisting <> "") Begin
            Move (ShownPath(phoCoverage(oBuilder), sExisting, Analysis.WS.sHome)) to sExisting
            If (iState = CI_DFUnitThere) Begin
                Send FTInfoBox (Analysis.WS.sName + " has a test program already, " + sExisting + ", and DFUnit is installed: there is nothing to set up." + sCRLF + sCRLF + ;
                    "To compile the test program: open the workspace in the Studio and compile " + sExisting + ". If the workspace is open in the Studio already, close it and open it again first - the Studio reads the workspace file only when it opens it." + sCRLF + sCRLF + ;
                    "For more tests: Write test stubs, and copy the stubs you want into the test program's folder.") "Set up test program"
                Procedure_Return
            End
            If (iState = CI_DFUnitNotInstalled and DfCliFile(oBuilder) = "") Begin
                Send FTInfoBox (Analysis.WS.sName + " has a test program already, " + sExisting + "." + sCRLF + sCRLF + ;
                    "The workspace file names DFUnit, but DFUnit is not installed, and it cannot be installed from here: DataFlex's df-cli.exe is not on this computer." + sCRLF + sCRLF + ;
                    "Open the workspace in the Studio: it installs DFUnit by itself.") "Set up test program"
                Procedure_Return
            End
            Get AskInstallDFUnit iState (Analysis.WS.sName + " has a test program already, " + sExisting + ". The test program cannot be compiled until DFUnit is installed." + sCRLF + sCRLF) ;
                "Nothing is changed or installed." to bInstall
            If (bInstall = False) Begin
                Procedure_Return
            End
            Send Cursor_Wait of Cursor_Control
            Get EnsureDFUnit of oBuilder Analysis (&asLog) to bOk
            Send Cursor_Ready of Cursor_Control
            Set psAnalyzed to ""
            Send FTInfoBox (StrJoinFromArray(asLog, sCRLF) + sCRLF + sCRLF + "Next: if the workspace is open in the Studio, close it and open it again.") "Install DFUnit"
            Procedure_Return
        End

        Get TestFolder of oBuilder Analysis.WS.sHome to sFolder
        Get FTYesNoBox ("Set up a DFUnit test program for " + Analysis.WS.sName + "?" + sCRLF + sCRLF + ;
            "The test program, its root fixture and the test stubs for the methods the combo names go into a new folder: " + sFolder + sCRLF + sCRLF + ;
            "The workspace file is changed to name that folder and the test program. The old one is kept beside it, as a .bak file." + sCRLF + sCRLF + ;
            "If the workspace is open in the Studio, close it first.") "Set up test program" MB_DEFBUTTON1 to iAnswer
        If (iAnswer <> MBR_Yes) Begin
            Procedure_Return
        End

        // DFUnit: installed now, or left to the user - asked only when it is missing
        Move False to bInstall
        If (iState <> CI_DFUnitThere) Begin
            If (iState = CI_DFUnitNone) Begin
                Move "The test program is set up, but DFUnit is not added. Add DFUnit to the workspace yourself - as a library or a package - before you compile the test program." to sNo
            End
            Else Begin
                Move "The test program is set up, but DFUnit is not installed now. The Studio installs it the next time it opens the workspace." to sNo
            End
            Get AskInstallDFUnit iState ("The test program needs DFUnit." + sCRLF + sCRLF) sNo to bInstall
        End

        Send Cursor_Wait of Cursor_Control
        Get SetUpTestProgram of oBuilder Analysis (TopWanted(Self)) bInstall (&asLog) to iResult
        Send Cursor_Ready of Cursor_Control
        If (iResult <> CI_BuilderSetUpRefused and iResult <> CI_BuilderSetUpHasProgram) Begin
            Set Value of oOutput_fm to sFolder
        End
        // The workspace file has changed: the next step analyzes it again
        If (iResult = CI_BuilderSetUpDone or iResult = CI_BuilderSetUpNotInstalled) Begin
            Set psAnalyzed to ""
            Set pbHasTestProgram to True
            Set piPendingStubs to -1
        End
        Send FTInfoBox (StrJoinFromArray(asLog, sCRLF)) "Set up test program"
    End_Procedure

    // The stubs filled in by an AI coding tool: Claude Code, started in a console window in the workspace folder with
    // the first prompt (FillPrompt) - it reads AGENTS.md beside the stubs, and asks before each change it makes and
    // each command it runs, so the user watches it work and answers there. Without Claude Code on this computer the
    // prompt goes on the clipboard, for whichever AI coding tool the user has. The stubs are the ones written last
    // (the Files go to folder), else the test program's - a test program set up before AGENTS.md was written gets one
    // now - else the builder's own folder. Its AGENTS.md is written again first, from this analysis.
    Procedure FillInWithAI
        tBuilderResult Analysis
        String[] asFolders asLog
        String sSws sFolder sPrompt sClaude sCRLF sComSpec sGit sProgram sTestFolder sTitle sAsk sReads
        Integer iAnswer
        Boolean bOk bMore

        Move (Character(13) + Character(10)) to sCRLF
        Get Value of oWorkspace_fm to sSws
        If ((Trim(sSws) <> psAnalyzed(Self)) or (psAnalyzed(Self) = "")) Begin
            If (AnalyzeWorkspace(Self) = False) Begin
                Procedure_Return
            End
        End
        Get pResult to Analysis
        If (Analysis.WS.sError <> "") Begin
            Procedure_Return
        End
        // The run panel shows at once: writing AGENTS.md reads the last test run's results, and takes a moment
        Send Cursor_Wait of Cursor_Control
        Send ShowRunStep of oBuilderRunPanel "Fill in with Claude Code" ("Writing " + CS_BuilderAgentsFile + ", the instructions for the AI...") ""

        // The stubs written last, in this session
        Get Value of oOutput_fm to sFolder
        Move sFolder to asFolders[0]
        Get AgentsFolder of oBuilder asFolders to sFolder
        // Else the test program's: its stubs are the ones it compiles. One set up before this program wrote
        // AGENTS.md gets one now.
        If (sFolder = "") Begin
            Get TestFolder of oBuilder Analysis.WS.sHome to sTestFolder
            Get ExistingTestProgram of oBuilder Analysis to sProgram
            If (sProgram <> "" and Lowercase(Left(sProgram, RightPos("\", sProgram))) = Lowercase(sTestFolder)) Begin
                Move sTestFolder to asFolders[0]
                Get AgentsFolder of oBuilder asFolders to sFolder
                If (sFolder = "") Begin
                    Get WriteAgentFiles of oBuilder Analysis (TopWanted(Self)) sTestFolder sProgram (&asLog) to bOk
                    Get AgentsFolder of oBuilder asFolders to sFolder
                End
            End
        End
        // Else the builder's own folder - made for Add more tests, which needs no stubs
        Get IsMoreTestsStep to bMore
        If (sFolder = "") Begin
            Get StubFolder of oBuilder Analysis.WS.sHome to sTestFolder
            Move sTestFolder to asFolders[0]
            Get AgentsFolder of oBuilder asFolders to sFolder
            If (sFolder = "" and bMore) Begin
                Move (rfDirectoryCreateEx(sTestFolder, False)) to bOk
                Move sTestFolder to sFolder
            End
        End
        // Written again, from this analysis: the methods still without a test, and the commands of this release
        If (sFolder <> "") Begin
            Get ExistingTestProgram of oBuilder Analysis to sProgram
            Get WriteAgentFiles of oBuilder Analysis (TopWanted(Self)) sFolder sProgram (&asLog) to bOk
        End
        Send Stop_StatusPanel of oBuilderRunPanel
        Send Cursor_Ready of Cursor_Control
        If (sFolder = "") Begin
            Send FTInfoBox ("There are no test stubs to fill in yet." + sCRLF + sCRLF + ;
                "Write test stubs, or Set up test program, first: both write the stubs, and " + CS_BuilderAgentsFile + " beside them - the instructions for an AI coding tool.") "Fill in the stubs"
            Procedure_Return
        End

        If (piLastFailed(Self) > 0) Begin
            Get CheckPrompt of oBuilder sFolder Analysis.WS.sHome to sPrompt
            Move "Check failing tests" to sTitle
            Move "Claude Code can check the failing tests for you: fix a test that is wrong, and mark one that shows a bug in the code under test." to sAsk
            Move " - the failing tests are listed there first - and does what it says." to sReads
        End
        Else If (bMore) Begin
            Get MorePrompt of oBuilder sFolder Analysis.WS.sHome to sPrompt
            Move "Add more tests" to sTitle
            Move "Claude Code can add more tests for you: for the tested methods with many branches and few tests - more If, Case and loop branches than tests that call them by name." to sAsk
            Move (" - the methods are listed there under Methods that need more tests, at most " + String(CI_BuilderMoreTop) + " - and adds a test for each way through them that no test takes yet.") to sReads
        End
        Else Begin
            Get FillPrompt of oBuilder sFolder Analysis.WS.sHome to sPrompt
            Move "Fill in the stubs" to sTitle
            Move "Claude Code can fill in the test stubs for you." to sAsk
            Move " and fills in the stubs, riskiest first." to sReads
        End
        Move (rfSetClipboardText(sPrompt)) to bOk
        Get ClaudeCodeFile of oBuilder to sClaude
        If (sClaude = "") Begin
            Send FTInfoBox ("Claude Code was not found on this computer, so it cannot be started from here." + sCRLF + sCRLF + ;
                "Any AI coding tool can do it: start it in the workspace folder, " + Analysis.WS.sHome + ", and give it this instruction - it is copied already, ready to paste:" + sCRLF + sCRLF + ;
                sPrompt + sCRLF + sCRLF + ;
                "The instructions it reads are in " + sFolder + CS_BuilderAgentsFile + ".") sTitle
            Procedure_Return
        End

        Move "" to sGit
        If (InGitRepository(oBuilder, Analysis.WS.sHome) = False) Begin
            Move ("Careful: the workspace is not in a git repository, so what Claude changes cannot easily be seen or undone. Work on a copy of the workspace, or put it in git first." + sCRLF + sCRLF) to sGit
        End
        Get FTYesNoBox (sAsk + sCRLF + sCRLF + ;
            "It opens in a new window, in " + Analysis.WS.sHome + ", and starts with this instruction:" + sCRLF + sCRLF + ;
            sPrompt + sCRLF + sCRLF + ;
            "It reads " + sFolder + CS_BuilderAgentsFile + sReads + " Before each change and each command it asks you, in that window. It uses your Claude plan or account, and the model set in Claude Code - type /model in its window to change it." + sCRLF + sCRLF + ;
            sGit + ;
            "The instruction is also copied, so you can paste it into another AI coding tool instead." + sCRLF + sCRLF + ;
            "Start Claude Code now?" + sCRLF + ;
            "Yes - start it." + sCRLF + ;
            "No - do not start it.") sTitle (If((sGit = ""), MB_DEFBUTTON1, MB_DEFBUTTON2)) to iAnswer
        If (iAnswer <> MBR_Yes) Begin
            Procedure_Return
        End
        Get_Environment "ComSpec" to sComSpec
        If (Trim(sComSpec) = "") Begin
            Move "cmd.exe" to sComSpec
        End
        Send vShellExecute "open" (Trim(sComSpec)) (ClaudeCodeParameters(oBuilder, sClaude, sPrompt)) Analysis.WS.sHome
    End_Procedure

    // The test program compiled (df-cli) and its tests run; their results - how many passed, and each failure's
    // message - shown above the report. Then the workspace is analyzed again, so the methods the tests now call
    // leave the list.
    Procedure RunTests
        tBuilderResult Analysis
        tBuilderTestFailure[] aFailures
        String[] asLog asResults asWaiting
        String sSws sProgram sResults sExe sRoot
        Integer iTests iKnown iTestsBefore iPromoted iAdded
        Boolean bOk bKept

        Get Value of oWorkspace_fm to sSws
        If ((Trim(sSws) <> psAnalyzed(Self)) or (psAnalyzed(Self) = "")) Begin
            If (AnalyzeWorkspace(Self) = False) Begin
                Procedure_Return
            End
        End
        Get pResult to Analysis
        If (Analysis.WS.sError <> "") Begin
            Procedure_Return
        End
        // The run panel shows at once: finding the test program and moving the filled-in stubs take a moment too
        Send Cursor_Wait of Cursor_Control
        Send ShowRunStep of oBuilderRunPanel "Run tests" "Getting ready to run the tests..." ""
        Get ExistingTestProgram of oBuilder Analysis to sProgram
        If (sProgram = "") Begin
            Send Stop_StatusPanel of oBuilderRunPanel
            Send Cursor_Ready of Cursor_Control
            Send FTInfoBox "The workspace has no DFUnit test program yet, so there are no tests to run: '2. Set up test program' writes one." "Run tests"
            Procedure_Return
        End

        // Kept tests: the stubs filled in since the last run move up to the other tests first
        Move (KeepTestsKey(Self) <> "" and ReadInteger(ghoApplication, CS_BuilderSettings, KeepTestsKey(Self), 0) = 1) to bKept
        If (bKept) Begin
            Get RootFixtureFile of oBuilder Analysis sProgram to sRoot
            If (sRoot <> "") Begin
                Get PromoteFilledStubs of oBuilder Analysis sRoot (&asLog) to iPromoted
                If (iPromoted > 0) Begin
                    Get AddKeptUsesToRoot of oBuilder sRoot (KeptTestsFolder(oBuilder, Analysis.WS.sHome)) sProgram (&asLog) to iAdded
                End
            End
        End

        // The run panel shows what runs and how long it has run, against the last time (saved per test program)
        Get LastRunTestCount of oBuilder Analysis sProgram to iTestsBefore
        Get TestProgramExe of oBuilder sProgram to sExe
        Set piExpectedBuildSeconds of oBuilder to (ReadInteger(ghoApplication, CS_BuilderSettings, ("BuildSeconds " + sProgram), 0))
        Set piExpectedTestSeconds  of oBuilder to (ReadInteger(ghoApplication, CS_BuilderSettings, ("TestSeconds " + sProgram), 0))
        Set phoRunPanel of oBuilder to oBuilderRunPanel
        Send ShowRunStep of oBuilderRunPanel "Run tests" ("Compiling the test program, " + sExe + " (df-cli)...") ""
        Get BuildTestProgram of oBuilder Analysis sProgram (&asLog) to bOk
        If (bOk) Begin
            Send WriteInteger of ghoApplication CS_BuilderSettings ("BuildSeconds " + sProgram) (piBuildSeconds(oBuilder))
            Send ShowRunStep of oBuilderRunPanel "Run tests" ("Running the tests of " + sExe + "...") ;
                (If((iTestsBefore > 0), (String(iTestsBefore) + " tests at the last run"), ""))
            Get RunTestProgram of oBuilder Analysis sProgram (&asLog) to sResults
            If (sResults <> "") Begin
                Send WriteInteger of ghoApplication CS_BuilderSettings ("TestSeconds " + sProgram) (piTestSeconds(oBuilder))
            End
            If (sResults <> "") Begin
                // Each failure with its file and line, and marked when it is a known bug
                Get LastRunFailures of oBuilder Analysis sProgram (&iTests) to aFailures
                Get ResultLines of oBuilder iTests aFailures Analysis.WS.sHome to asResults
                If (SizeOfArray(asResults) = 0) Begin
                    Move "The test program ran, but has no tests yet." to asLog[SizeOfArray(asLog)]
                End
                // Stubs Write test stubs wrote are not run until they are copied in: a clean run says nothing of them
                If (bKept = False) Begin
                    Get WaitingStubFiles of oBuilder Analysis.WS.sHome Analysis.asFiles to asWaiting
                End
                If (SizeOfArray(asWaiting) > 0) Begin
                    Move ("    ! " + String(SizeOfArray(asWaiting)) + If((SizeOfArray(asWaiting) = 1), " stub file", " stub files") + " in " + NewStubsFolder(oBuilder, Analysis.WS.sHome) + ;
                        If((SizeOfArray(asWaiting) = 1), " is", " are") + " not in the test program, so " + If((SizeOfArray(asWaiting) = 1), "it", "they") + " did not run. Copy those you want into " + ;
                        Left(sProgram, RightPos("\", sProgram)) + " and Use each in " + CS_BuilderTestRoot + ".") to asResults[SizeOfArray(asResults)]
                End
            End
        End
        Set phoRunPanel of oBuilder to 0
        Send Cursor_Ready of Cursor_Control

        // For the Next line
        If (sResults = "") Begin
            Set piLastFailed to -2
        End
        Else If (SizeOfArray(asResults) = 0) Begin
            Set piLastFailed to -1
        End
        Else Begin
            // Only those to check: a known bug fails on purpose, and so does a stub not filled in yet
            Get KnownBugCount of oBuilder aFailures to iKnown
            Set piLastFailed to (SizeOfArray(aFailures) - iKnown - UnfilledStubCount(oBuilder, aFailures))
            Set piKnownBugs to iKnown
        End
        Move (AppendArray(asResults, asLog)) to asResults
        Move (InsertInArray(asResults, 0, ("---- Run tests, " + String(CurrentDateTime()) + " - " + sProgram))) to asResults
        Set pasTestResults to asResults
        // The panel stays up: AnalyzeWorkspace shows it for the analysis, and closes it once the results show
        Get AnalyzeWorkspace to bOk
    End_Procedure

    // The workspace opened in the DataFlex Studio this program runs on - to run the tests in its debugger.
    Procedure OpenInStudio
        String[] asMissing
        String sSws sStudio sCRLF
        Integer iAnswer

        Get Value of oWorkspace_fm to sSws
        Move (Trim(sSws)) to sSws
        If (sSws = "") Begin
            Send FTInfoBox "Choose a workspace first: the .sws file of the workspace to open." "Open in Studio"
            Procedure_Return
        End
        If (vFilePathExists(sSws) = 0) Begin
            Send FTInfoBox (sSws + " is not there.") "Open in Studio"
            Procedure_Return
        End
        Move (Character(13) + Character(10)) to sCRLF
        Get StudioFile of oBuilder to sStudio
        If (sStudio = "") Begin
            Send FTInfoBox "The DataFlex Studio was not found on this computer." "Open in Studio"
            Procedure_Return
        End
        // A library the workspace names is not there: the Studio would only say it failed to load the workspace
        Get MissingLibraries of oBuilder sSws to asMissing
        If (SizeOfArray(asMissing) > 0) Begin
            Get FTYesNoBox ("The Studio cannot load this workspace: it names " + If((SizeOfArray(asMissing) = 1), "a library that is not there:", "libraries that are not there:") + sCRLF + sCRLF + ;
                StrJoinFromArray(asMissing, sCRLF) + sCRLF + sCRLF + ;
                "The path is from the workspace file, from its own folder. A copy of a workspace needs its libraries beside it, as the original has them - copy them there first." + sCRLF + sCRLF + ;
                "Open it in the Studio anyway?" + sCRLF + ;
                "Yes - open it; the Studio offers to repair it." + sCRLF + ;
                "No - do not open it.") "Open in Studio" MB_DEFBUTTON2 to iAnswer
            If (iAnswer <> MBR_Yes) Begin
                Procedure_Return
            End
        End
        Send vShellExecute "open" sStudio ('"-x' + sSws + '"') (Left(sSws, RightPos("\", sSws)))
    End_Procedure

    // Step 2: a workspace without a test program gets one (Set up test program); one that has it gets stubs for its
    // next riskiest methods (Write test stubs). Which one, the analysis tells - made first when there is none.
    Procedure Step2
        String sSws
        Get Value of oWorkspace_fm to sSws
        If ((Trim(sSws) <> psAnalyzed(Self)) or (psAnalyzed(Self) = "")) Begin
            If (AnalyzeWorkspace(Self) = False) Begin
                Procedure_Return
            End
        End
        If (pbHasTestProgram(Self)) Begin
            Send WriteTestStubs
        End
        Else Begin
            Send SetUpTestProgram
        End
        Send UpdateSteps
    End_Procedure

    // What to do now, for the Next line: from the last analysis, Set up, Write test stubs and Run tests.
    Function NextStep Returns String
        tBuilderResult Analysis
        String sDone
        Integer iPending iFailed

        Get pResult to Analysis
        Get piPendingStubs to iPending
        Get piLastFailed to iFailed
        If (psAnalyzed(Self) = "" and pbHasTestProgram(Self) = False) Begin
            Function_Return "choose the workspace's .sws file, and click 1. Analyze."
        End
        If (psAnalyzed(Self) <> "" and Analysis.WS.sError <> "") Begin
            Function_Return "choose a workspace that can be read - the report says what went wrong."
        End
        If (pbHasTestProgram(Self) = False) Begin
            Function_Return "click 2. Set up test program - the workspace has no unit tests yet. It writes a test program, with a stub for each of the riskiest methods."
        End
        If (psStubsWritten(Self) <> "") Begin
            Function_Return "copy the stubs you want from the Stubs folder under Files go to into the test program's folder, and Use each file in its root fixture. Then 3. Fill in."
        End
        If (iFailed > 0) Begin
            Function_Return (String(iFailed) + If((iFailed = 1), " test fails", " tests fail") + " - click 3. Check failing tests: Claude Code fixes a test that is wrong, and marks one that shows a bug in the code. Or open the test - the report says where it is.")
        End
        If (iPending = -1) Begin
            Function_Return "click 3. Fill in with Claude Code - or fill in the stubs by hand. Then 4. Run tests."
        End
        If (iPending > 0) Begin
            Function_Return ("click 3. Fill in with Claude Code - " + String(iPending) + If((iPending = 1), " stub still has", " stubs still have") + " a TODO. Or fill them in by hand. Then 4. Run tests.")
        End
        If (iFailed = -1) Begin
            Function_Return "click 4. Run tests."
        End
        If (iFailed = -2) Begin
            Function_Return "the tests did not run - the report says why. Fix it, and click 4. Run tests again."
        End
        If (piKnownBugs(Self) > 0) Begin
            Move (String(piKnownBugs(Self)) + If((piKnownBugs(Self) = 1), " known bug fails", " known bugs fail") + " - the tests marked // Shows a bug: - until the code is fixed; every other test passes.") to sDone
        End
        Else Begin
            Move "every test passes." to sDone
        End
        If (IsMoreTestsStep(Self)) Begin
            Move (sDone + " Click 3. Add more tests: Claude Code adds tests to the tested methods with many branches and few tests.") to sDone
            If (SizeOfArray(Analysis.aRisk) > 0) Begin
                Move (sDone + " Or 2. Write test stubs, for the next riskiest methods without a test.") to sDone
            End
            Function_Return sDone
        End
        If (SizeOfArray(Analysis.aRisk) > 0) Begin
            Function_Return (sDone + " To test more methods, click 2. Write test stubs - for the next riskiest ones.")
        End
        Function_Return (sDone + " Every method worth a test has one.")
    End_Function

    // Step 2's label, and the Next line, from what is known now.
    Procedure UpdateSteps
        Set Label of oStep2_btn to (If(pbHasTestProgram(Self), "2. Write test stubs", "2. Set up test program..."))
        If (piLastFailed(Self) > 0) Begin
            Set Label of oFillIn_btn to "3. Check failing tests..."
        End
        Else If (IsMoreTestsStep(Self)) Begin
            Set Label of oFillIn_btn to "3. Add more tests..."
        End
        Else Begin
            Set Label of oFillIn_btn to "3. Fill in with Claude Code..."
        End
        Set Label of oNext_tb to ("Next: " + NextStep(Self))
    End_Procedure

    // Shown in the report until the first analysis: the four steps.
    Function HowItWorksText Returns String
        String[] asLines
        Move "How it works - four steps, left to right:" to asLines[0]
        Move "" to asLines[1]
        Move "1. Analyze reads the workspace and lists its riskiest methods that no unit test calls yet. Nothing is written." to asLines[2]
        Move "" to asLines[3]
        Move "2. Set up test program gives a workspace without unit tests a DFUnit test program, with a test stub for each" to asLines[4]
        Move "   of the riskiest methods. A workspace that has a test program gets Write test stubs here instead: stubs for" to asLines[5]
        Move "   its next riskiest methods." to asLines[6]
        Move "" to asLines[7]
        Move "3. Fill in with Claude Code fills in the stubs: real values, and the result each method should give. Or fill" to asLines[8]
        Move "   them in by hand. A stub fails with a TODO until it is filled in." to asLines[9]
        Move "" to asLines[10]
        Move "4. Run tests compiles the test program, runs the tests, shows which pass, and analyzes again: the methods the" to asLines[11]
        Move "   tests call drop off the list. When a test fails, step 3 becomes Check failing tests: Claude Code fixes a test" to asLines[12]
        Move "   that is wrong, and marks one that shows a bug in the code - reported as KNOWN BUG from then on. Open in" to asLines[13]
        Move "   Studio opens the workspace, to step through a failing test." to asLines[14]
        Move "" to asLines[15]
        Move "When every test passes, step 3 becomes Add more tests: for methods with many branches, few tests - a test calls" to asLines[16]
        Move "them, but they have more If, Case and loop branches than tests. Claude Code adds tests for the branches - then 4 again." to asLines[17]
        Move "" to asLines[18]
        Move "The Next line above says what to do now." to asLines[19]
        Function_Return (StrJoinFromArray(asLines, (Character(13) + Character(10))))
    End_Function

    // The 'Stubs to write:' choices made again from the last analysis: only the numbers below the methods worth a
    // test it found, then "All N methods worth a test" - a workspace with 17 gets that one choice, as 20 or 100
    // would give the same 17. The workspace's saved choice (TopKey: the number, -1 = All) is shown again; without
    // one, the choice made stays when it is still there. A number no longer offered is All.
    Procedure RefreshTopChoices
        String sOld sChoice sKey
        Integer iItem iCount iSaved

        Get Value of oTop_cf to sOld
        Get TopKey to sKey
        Move 0 to iSaved
        If (sKey <> "") Begin
            Get ReadInteger of ghoApplication CS_BuilderSettings sKey 0 to iSaved
        End
        If (iSaved > 0) Begin
            Move (String(iSaved) + " riskiest methods") to sOld
        End
        Set pbFillingTop to True
        Send Combo_Delete_Data of oTop_cf
        Send Combo_Fill_List of oTop_cf
        Get Combo_Item_Count of oTop_cf to iCount
        Move (Combo_Value(oTop_cf, (iCount - 1))) to sChoice
        If (iSaved <> -1) Begin
            For iItem from 0 to (iCount - 2)
                If (Combo_Value(oTop_cf, iItem) = sOld) Begin
                    Move sOld to sChoice
                End
            Loop
        End
        Set Value of oTop_cf to sChoice
        Set pbFillingTop to False
    End_Procedure

    // The List: choices made again from the last analysis, with how many each list holds; the choice made stays.
    Procedure RefreshListChoices
        Integer eList
        Get ListWanted to eList
        Send Combo_Delete_Data of oList_cf
        Send Combo_Fill_List of oList_cf
        Set Value of oList_cf to (Combo_Value(oList_cf, eList))
    End_Procedure

    // ---- The controls ---------------------------------------------------------------------------------------------

    Object oWorkspace_fm is a cRDCForm
        Set Size to 13 440
        Set Location to 10 70
        Set Label to "Workspace:"
        Set Label_Justification_Mode to JMode_Right
        Set Label_Col_Offset to 2
        Set psToolTip to "The .sws file of the workspace to analyze"
        Set peAnchors to anTopLeftRight
    End_Object

    Object oBrowse_btn is a cRDCButton
        Set Size to 13 70
        Set Location to 10 514
        Set Label to "Browse..."
        Set psToolTip to "Choose the workspace's .sws file"
        Set peAnchors to anTopRight

        Procedure OnClick
            String sFile sFolder
            Get Value of oWorkspace_fm to sFile
            Move (Trim(sFile)) to sFile
            Move "" to sFolder
            If (sFile <> "") Begin
                Move (Left(sFile, RightPos("\", sFile))) to sFolder
            End
            Move (vSelect_File("Workspace files (*.sws)|*.sws", "Choose a workspace", sFolder)) to sFile
            If (sFile <> "") Begin
                Set Value of oWorkspace_fm to sFile
            End
        End_Procedure
    End_Object

    Object oTop_cf is a cRDCComboForm
        Set Size to 13 140
        Set Location to 28 70
        Set Label to "Stubs to write:"
        Set Label_Justification_Mode to JMode_Right
        Set Label_Col_Offset to 2
        Set Entry_State to False
        Set psToolTip to "How many stubs the next '2. Write test stubs' writes, for the riskiest methods that have no test - a method that already has a stub waiting gets no second one. It does not change what '4. Run tests' runs: that is every test in the test program. Views, dialogs and programs get no stubs - DFUnit cannot test them well. Saved per workspace."

        // Before an analysis: the usual choices. After one (RefreshTopChoices): only the numbers below the methods
        // worth a test it found, and All with their number.
        Procedure Combo_Fill_List
            tBuilderResult Analysis
            Integer iCount
            If (psAnalyzed(oTestBuilder) = "") Begin
                Send Combo_Add_Item "20 riskiest methods"
                Send Combo_Add_Item "50 riskiest methods"
                Send Combo_Add_Item "100 riskiest methods"
                Send Combo_Add_Item "All methods worth a test"
                Procedure_Return
            End
            Get pResult of oTestBuilder to Analysis
            Move (SizeOfArray(Analysis.aRisk)) to iCount
            If (iCount > 20) Begin
                Send Combo_Add_Item "20 riskiest methods"
            End
            If (iCount > 50) Begin
                Send Combo_Add_Item "50 riskiest methods"
            End
            If (iCount > 100) Begin
                Send Combo_Add_Item "100 riskiest methods"
            End
            Send Combo_Add_Item ("All " + String(iCount) + If((iCount = 1), " method worth a test", " methods worth a test"))
        End_Procedure

        Procedure End_Construct_Object
            Forward Send End_Construct_Object
            Send Combo_Fill_List
            Set Value to (Combo_Value(Self, 0))
        End_Procedure

        // The report follows the choice, once there is one, and the choice is saved for the analysed workspace
        // (TopKey): the number, -1 for All
        Procedure OnChange
            String sKey sValue
            If (psAnalyzed(oTestBuilder) = "" or pbFillingTop(oTestBuilder)) Begin
                Procedure_Return
            End
            Get TopKey of oTestBuilder to sKey
            Get Value to sValue
            If (sKey <> "" and Trim(sValue) <> "") Begin
                Send WriteInteger of ghoApplication CS_BuilderSettings sKey (If((Left(Trim(sValue), 3) = "All"), -1, Integer(Left(Trim(sValue), (Pos(" ", Trim(sValue) + " ") - 1)))))
            End
            Send ShowReport
        End_Procedure
    End_Object

    // Where Write test stubs puts the stubs of the analysed workspace: the answer KeepTestsWanted saves, to see and to
    // change. Changing it changes nothing that was written: the kept folder, its stubs, the workspace file's path and
    // the Use lines stay.
    Object oKeepTests_cf is a cRDCComboForm
        Set Size to 13 220
        Set Location to 28 290
        Set Label to "New stubs go:"
        Set Label_Justification_Mode to JMode_Right
        Set Label_Col_Offset to 2
        Set Entry_State to False
        Set psToolTip to "What happens to new stubs. 'Into DFUnitTests\Stubs, kept with the tests': they stay in DFUnitTests\Stubs and the test program runs them; once filled in, '4. Run tests' moves them to DFUnitTests. 'Into DFUnitTests\Stubs, copied by hand': they are replaced at each run, and you copy the ones you want. Saved per workspace."

        Procedure Combo_Fill_List
            Send Combo_Add_Item CS_BuilderKeepAsk
            Send Combo_Add_Item CS_BuilderKeepYes
            Send Combo_Add_Item CS_BuilderKeepNo
        End_Procedure

        Procedure End_Construct_Object
            Forward Send End_Construct_Object
            Send Combo_Fill_List
            Set Value to CS_BuilderKeepAsk
        End_Procedure

        // A choice is saved for the analysed workspace at once
        Procedure OnChange
            String sKey sValue
            Get KeepTestsKey of oTestBuilder to sKey
            If (sKey <> "") Begin
                Get Value to sValue
                Send WriteInteger of ghoApplication CS_BuilderSettings sKey (If((sValue = CS_BuilderKeepYes), 1, If((sValue = CS_BuilderKeepNo), 2, 0)))
            End
        End_Procedure
    End_Object

    Object oOutput_fm is a cRDCForm
        Set Size to 13 440
        Set Location to 46 70
        Set Label to "Files go to:"
        Set Label_Justification_Mode to JMode_Right
        Set Label_Col_Offset to 2
        Set Enabled_State to False
        Set psToolTip to "Where '2. Write test stubs' writes: the report, AGENTS.md, the stubs in its Stubs folder - and, when the workspace keeps its tests there, every test file"
        Set peAnchors to anTopLeftRight
    End_Object

    Object oOpen_btn is a cRDCButton
        Set Size to 13 70
        Set Location to 46 514
        Set Label to "Show in Explorer"
        Set psToolTip to "Open this folder in Windows Explorer"
        Set peAnchors to anTopRight

        Procedure OnClick
            String sFolder
            Get Value of oOutput_fm to sFolder
            If (Trim(sFolder) = "") Begin
                Send FTInfoBox "Analyze a workspace first: its files go to a folder of their own in it." "Show in Explorer"
                Procedure_Return
            End
            If (vFolderExists(sFolder) = False) Begin
                Send FTInfoBox (sFolder + " is not there yet: '2. Write test stubs' makes it.") "Show in Explorer"
                Procedure_Return
            End
            Send vShellExecute "open" sFolder "" ""
        End_Procedure
    End_Object

    Object oAnalyze_btn is a cRDCButton
        Set Size to 13 70
        Set Location to 64 70
        Set Label to "1. Analyze"
        Set psToolTip to "Read the workspace and show which methods to unit test first - nothing is written"
        Set Default_State to True

        Procedure OnClick
            Boolean bOk
            Get AnalyzeWorkspace to bOk
        End_Procedure
    End_Object

    // Step 2: Set up test program, or - once the workspace has one - Write test stubs (Step2, UpdateSteps)
    Object oStep2_btn is a cRDCButton
        Set Size to 13 100
        Set Location to 64 144
        Set Label to "2. Set up test program..."
        Set psToolTip to "A workspace without unit tests: write a DFUnit test program, with a stub for each of the riskiest methods, and name it in the workspace file. A workspace with a test program: write stubs for its next riskiest methods into DFUnitTests\Stubs"

        Procedure OnClick
            Send Step2
        End_Procedure
    End_Object

    Object oFillIn_btn is a cRDCButton
        Set Size to 13 112
        Set Location to 64 248
        Set Label to "3. Fill in with Claude Code..."
        Set psToolTip to "Start Claude Code in the workspace folder to fill in the test stubs, as AGENTS.md beside them says - or put the prompt on the clipboard for another AI coding tool. It checks failing tests when a test fails, and adds more tests when every test passes"

        Procedure OnClick
            Send FillInWithAI
        End_Procedure
    End_Object

    // Enabled once the workspace has a test program (pbHasTestProgram: AnalyzeWorkspace, SetUpTestProgram). Asked
    // through IsEnabled: cRDCButton sets Enabled_State from it when idle, so setting Enabled_State does not last.
    Object oRunTests_btn is a cRDCButton
        Set Size to 13 70
        Set Location to 64 364
        Set Label to "4. Run tests"
        Set psToolTip to "Compile the test program and run its tests: the results show above the report, and the methods the tests now call leave the list. Enabled once the workspace has a test program - '2. Set up test program' writes one"

        Function IsEnabled Returns Boolean
            Function_Return (pbHasTestProgram(oTestBuilder))
        End_Function

        Procedure OnClick
            Send RunTests
        End_Procedure
    End_Object

    Object oStudio_btn is a cRDCButton
        Set Size to 13 70
        Set Location to 64 514
        Set Label to "Open in Studio"
        Set psToolTip to "Open the workspace in the DataFlex Studio, to run the tests in its debugger"
        Set peAnchors to anTopRight

        Procedure OnClick
            Send OpenInStudio
        End_Procedure
    End_Object

    // What to do now (NextStep), kept current by UpdateSteps
    Object oNext_tb is a TextBox
        Set Auto_Size_State to False
        Set Size to 16 574
        Set Location to 82 10
        Set Label to "Next: choose the workspace's .sws file, and click '1. Analyze'."
        Set FontWeight to fw_Bold
        Set peAnchors to anTopLeftRight
    End_Object

    // The overview (OverviewLines), after the last Run tests' results; until the first analysis, how it works
    Object oReport_edt is a cTextEdit
        Set Size to 95 574
        Set Location to 101 10
        Set Read_Only_State to True
        Set Typeface to "Consolas"
        Set FontPointHeight to 9
        Set peAnchors to anTopLeftRight
    End_Object

    // Which list the grid shows (ShowList)
    Object oList_cf is a cRDCComboForm
        Set Size to 13 300
        Set Location to 199 70
        Set Label to "List:"
        Set Label_Justification_Mode to JMode_Right
        Set Label_Col_Offset to 2
        Set Entry_State to False
        Set psToolTip to "Choose which methods the grid below shows. This only changes what you see - nothing is written. 'Test first': no test calls them yet, riskiest first. 'Need more tests': tests call them, but they have more If, Case and loop branches than tests. 'Hard to test': methods in views, dialogs and programs. Click a column header to sort by it."

        Procedure Combo_Fill_List
            tBuilderResult Analysis
            If (psAnalyzed(oTestBuilder) = "") Begin
                Send Combo_Add_Item "Test first - worth a test, and no test calls them"
                Send Combo_Add_Item "Need more tests - many branches, few tests"
                Send Combo_Add_Item "Hard to test - in views, dialogs and programs"
                Procedure_Return
            End
            Get pResult of oTestBuilder to Analysis
            Send Combo_Add_Item ("Test first - " + String(SizeOfArray(Analysis.aRisk)) + " worth a test, and no test calls them")
            Send Combo_Add_Item ("Need more tests - " + String(SizeOfArray(Analysis.aMore)) + " with many branches, few tests")
            Send Combo_Add_Item ("Hard to test - " + String(Analysis.iUI) + " in views, dialogs and programs")
        End_Procedure

        Procedure End_Construct_Object
            Forward Send End_Construct_Object
            Send Combo_Fill_List
            Set Value to (Combo_Value(Self, 0))
        End_Procedure

        Procedure OnChange
            If (psAnalyzed(oTestBuilder) <> "") Begin
                Send ShowList
            End
        End_Procedure
    End_Object

    // One list of methods at a time (ShowList): read only; a click on a column's header sorts by it, again the
    // other way round
    Object oMethods_grd is a cCJGrid
        Set Size to 112 574
        Set Location to 215 10
        Set peAnchors to anAll
        Set pbReadOnly to True
        Set pbFocusSubItems to False
        Set pbSelectionEnable to True
        Set pbHeaderReorders to True
        Set pbHeaderTogglesDirection to True

        Object oRank_col is a cCJGridColumn
            Set piWidth to 40
            Set psCaption to "#"
            Set peDataType to Mask_Numeric_Window
            Set peTextAlignment to xtpAlignmentRight
        End_Object
        Object oFile_col is a cCJGridColumn
            Set piWidth to 200
            Set psCaption to "File"
        End_Object
        Object oLine_col is a cCJGridColumn
            Set piWidth to 50
            Set psCaption to "Line"
            Set peDataType to Mask_Numeric_Window
            Set peTextAlignment to xtpAlignmentRight
        End_Object
        Object oMethod_col is a cCJGridColumn
            Set piWidth to 340
            Set psCaption to "Method"
        End_Object
        Object oClass_col is a cCJGridColumn
            Set piWidth to 140
            Set psCaption to "Class"
        End_Object
        Object oDecisions_col is a cCJGridColumn
            Set piWidth to 65
            Set psCaption to "Decisions"
            Set psToolTip to "The If, Else If, Case, While, For and Repeat lines in the method"
            Set peDataType to Mask_Numeric_Window
            Set peTextAlignment to xtpAlignmentRight
        End_Object
        Object oLines_col is a cCJGridColumn
            Set piWidth to 50
            Set psCaption to "Lines"
            Set psToolTip to "The code lines in the method"
            Set peDataType to Mask_Numeric_Window
            Set peTextAlignment to xtpAlignmentRight
        End_Object
        Object oCallers_col is a cCJGridColumn
            Set piWidth to 60
            Set psCaption to "Callers"
            Set psToolTip to "The code lines in the workspace that name the method"
            Set peDataType to Mask_Numeric_Window
            Set peTextAlignment to xtpAlignmentRight
        End_Object
        Object oNote_col is a cCJGridColumn
            Set piWidth to 240
            Set psCaption to "Note"
        End_Object

        Procedure LoadRows tBuilderListRow[] aRows
            tDataSourceRow[] TheData
            Integer iItem iRank iFile iLine iMethod iClass iDecisions iLines iCallers iNote

            If (not(IsComObjectCreated(Self))) Begin
                Procedure_Return
            End
            Get piColumnId of oRank_col to iRank
            Get piColumnId of oFile_col to iFile
            Get piColumnId of oLine_col to iLine
            Get piColumnId of oMethod_col to iMethod
            Get piColumnId of oClass_col to iClass
            Get piColumnId of oDecisions_col to iDecisions
            Get piColumnId of oLines_col to iLines
            Get piColumnId of oCallers_col to iCallers
            Get piColumnId of oNote_col to iNote
            For iItem from 0 to (SizeOfArray(aRows) - 1)
                Move aRows[iItem].iRank      to TheData[iItem].sValue[iRank]
                Move aRows[iItem].sShown     to TheData[iItem].sValue[iFile]
                Move aRows[iItem].iLine      to TheData[iItem].sValue[iLine]
                Move aRows[iItem].sDecl      to TheData[iItem].sValue[iMethod]
                Move aRows[iItem].sClass     to TheData[iItem].sValue[iClass]
                Move aRows[iItem].iDecisions to TheData[iItem].sValue[iDecisions]
                Move aRows[iItem].iLines     to TheData[iItem].sValue[iLines]
                Move aRows[iItem].iCallers   to TheData[iItem].sValue[iCallers]
                Move aRows[iItem].sNote      to TheData[iItem].sValue[iNote]
            Loop
            If (SizeOfArray(TheData) > 0) Begin
                Send ReInitializeData TheData False
                Send MoveToFirstRow
            End
            Else Begin
                Send InitializeData TheData
            End
        End_Procedure

        Procedure End_Construct_Object
            Forward Send End_Construct_Object
            Send BuilderDarkGrid Self
        End_Procedure
    End_Object

    Procedure End_Construct_Object
        String sSws
        Forward Send End_Construct_Object
        Get ReadString of ghoApplication CS_BuilderSettings CS_BuilderWorkspace "" to sSws
        Set Value of oWorkspace_fm to sSws
        Set Value of oReport_edt to (HowItWorksText(Self))
        Send BuilderDarkView Self
    End_Procedure

End_Object

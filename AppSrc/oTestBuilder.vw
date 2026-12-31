//****************************************************************************
// $Module type: View
// $Module name: oTestBuilder.vw
// $Author     : Nils Svedmyr, RDC Tools International
// Created     : 2026-12-06
//
// Description : DFUnitTestBuilder's one page: pick a workspace, Analyze it, read the report, and write test stubs for its
//               riskiest methods.
//
//               The four steps are numbered on the buttons, 1. Analyze to 4. Run tests, and the Next line under them says
//               what to do now; until the first analysis the report shows how it works. Step 2 is Set up test program for
//               a workspace without one, else Write test stubs.
//
//               Analyze reads the workspace and shows an overview below; 'Show methods...' opens its lists of methods,
//               one at a time, in a window of their own (BuilderMethodsDialog.dg); nothing is written. Write test stubs
//               writes the whole report into the workspace's DFUnitTests folder and the stubs into its Stubs folder - the
//               last run's files there go to the Recycle Bin first, unless the workspace keeps its tests there - and
//               changes no source file; the folder shows under the buttons, and Open shows it in Explorer. The combo says
//               how many of the riskiest methods are named first in the report and get a stub. Set up test program gives
//               a workspace without a DFUnit test program one, ready to build, after a Yes: it changes the workspace
//               file. Both write AGENTS.md beside the stubs, and Fill in stubs starts the AI coding tool chosen under it
//               on them, after a Yes. The last workspace is remembered.
//
// This code is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY;
// without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.
//****************************************************************************
Use cRDCView.pkg
Use cFTGridHost.pkg                 // the host of every control - a grid of 8 px columns (RDCFlexTron)
Use FTAllWebControlClasses.pkg      // cFTWebButton, cFTWebLabel, cFTWebHtmlBox
Use cBuilderWebControls.pkg         // cBuilderWebForm, cBuilderWebCombo: the fields and combos, with the value they show
Use FTMarkupBuilders.pkg            // FTHtmlEscape - the report's and the Next line's text in their HTML
Use cvFileDialogs.pkg               // vSelect_File (vWin32fh)
Use BuilderTheme.pkg                // BuilderIsDark, BuilderBandColor
Use FTMessageBox.dg                 // FTInfoBox, FTYesNoBox (RDCFlexTron)
Use cTestBuilder.pkg
Use cBuilderSteps.pkg               // cBuilderSteps: what the steps have to do, their captions and the Instructions line
Use cBuilderAISession.pkg           // cBuilderAISession: the AI tool step 3 started
Use RefactorFileIO.pkg              // rfFileSearchRecursive - DFSourceReader
Use cBuilderSettings.pkg            // the settings files - oBuilderSettings is made in DFUnitTestBuilder.src
Use Windows.pkg
Use cTimer.pkg                      // oAIWatch_tmr
Use cRDCAsyncProcess.pkg            // oAIProcess: the AI tool's window, started with its handle kept - RDCToolsLib

Define CS_BuilderWorkspace for "Workspace"
// CS_BuilderAIGivenStubs and CS_BuilderAIGivenEnded are in BuilderConstants.h.pkg: the window of the stubs the AI tool left
// (BuilderLeftStubsDialog.dg) changes the first too

Activate_View Activate_oTestBuilder for oTestBuilder
Object oTestBuilder is a cRDCView
    Set Size to 293 628
    Set piMinSize to 293 628
    Set Location to 2 2
    Set Label to "Test Builder"
    Set Border_Style to Border_Thick
    Set Maximize_Icon to True
    Set pbAutoActivate to True
    Set Icon to "UnitTestBuilder.ico"

    // The last Run tests' results, shown above the report until another workspace is analyzed
    Property String[] pasTestResults
    // True for the RefreshTopChoices of an analysis: with no choice saved it picks the smallest that writes a stub.
    // After a write the choice made stays.
    Property Boolean pbPickTop False
    // The Next line's text as SetNextText was last given it, to push it again with that line
    Property String psNextShown ""
    // True while RefreshTopChoices refills the box under button 2 - its OnChange then saves nothing
    Property Boolean pbFillingTop False
    Property Boolean pbFillingAlsoRun False
    Property Boolean pbFillingFillIn False
    // The report's text, as SetReportText last showed it - the box holds it as HTML
    Property String psReportText ""

    // The engine: reads and analyzes the workspace, writes its stubs and test program, compiles and runs its tests
    Object oBuilder is a cTestBuilder
    End_Object

    // What is known of the workspace shown, and what the four steps do and say now
    Object oSteps is a cBuilderSteps
        Set phoBuilder to oBuilder

        // The choice under button 2, as its box shows it
        Function TopChoice Returns String
            Function_Return (psShown(oTop_cf(oViewHost(oTestBuilder))))
        End_Function
    End_Object

    // The AI coding tool step 3 started: whether it still works, for which workspace, and what is to be done when it ends
    Object oAISession is a cBuilderAISession
        Set phoBuilder to oBuilder
        Set phoSettings to oBuilderSettings
    End_Object

    // ---- The steps ------------------------------------------------------------------------------------------------

    // 'Stubs left...': the window of the stubs the AI tool was given and left (BuilderLeftStubsDialog.dg). When it
    // changed a file or the settings - 'No test', 'Give to the AI tool again' - the workspace is analyzed again, so
    // the buttons, the Instructions line and the report count what is left.
    Procedure ShowLeftStubsWindow
        tBuilderResult Analysis
        Boolean bChanged bOk
        Get pResult of oSteps to Analysis
        If (SizeOfArray(paLeftStubs(oSteps)) = 0 or psAnalyzed(oSteps) = "") Begin
            Procedure_Return
        End
        Get ShowLeftStubs (oBuilder(Self)) (paLeftStubs(oSteps)) Analysis.WS.sHome (psAnalyzed(oSteps)) (NotTestedFile(oBuilder, Analysis.WS)) (NewStubsFolder(oBuilder, Analysis.WS.sHome)) to bChanged
        If (bChanged) Begin
            Get AnalyzeWorkspace to bOk
        End
    End_Procedure

    // The overview in the report box - after the last Run tests' results
    Procedure ShowReport
        tBuilderResult Analysis
        String[] asLines asTests
        Get pResult of oSteps to Analysis
        Get OverviewLines of oBuilder Analysis (TopWanted(oSteps)) to asLines
        Get pasTestResults to asTests
        If (SizeOfArray(asTests) > 0) Begin
            Move "" to asTests[SizeOfArray(asTests)]
            Move (AppendArray(asTests, asLines)) to asLines
        End
        Send SetReportText (StrJoinFromArray(asLines, (Character(13) + Character(10))))
    End_Procedure

    // Back to how the window starts, before any analysis: another workspace is in the field (2026-12-17: the last
    // workspace's analysis, step labels, report and choices stayed until Analyze). The steps first (psAnalyzed), so the choices'
    // OnChange saves nothing into the last workspace's settings.
    Procedure ResetForWorkspace
        String[] asNone

        Send ResetSteps of oSteps
        Send ForgetLastRun of oSteps
        Set pasTestResults to asNone
        Set pasAlsoRunGroups of oBuilder to asNone
        Set psConnectionsFile of oBuilder to ""
        Set pbFillingTop to True
        Send Combo_Delete_Data of (oTop_cf(oViewHost(Self)))
        Send Combo_Fill_List of (oTop_cf(oViewHost(Self)))
        Send ShowValue of (oTop_cf(oViewHost(Self))) (Combo_Value((oTop_cf(oViewHost(Self))), 0))
        Set pbFillingTop to False
        Set pbFillingAlsoRun to True
        Send Combo_Delete_Data of (oAlsoRun_cf(oViewHost(Self)))
        Send Combo_Fill_List of (oAlsoRun_cf(oViewHost(Self)))
        Send ShowValue of (oAlsoRun_cf(oViewHost(Self))) CS_BuilderAlsoRunNothing
        Set pbFillingAlsoRun to False
        Send ShowValue of (oKeepTests_cf(oViewHost(Self))) CS_BuilderKeepAsk
        Send ShowValue of (oOutput_fm(oViewHost(Self))) ""
        Send SetReportText (HowItWorksText(oSteps))
        Send UpdateSteps
    End_Procedure

    // The workspace sSws in the field, first in its list; under it the ones analyzed before (RecentWorkspaces). One whose
    // file is not there now is left out of the list, not forgotten: its drive may be back tomorrow.
    Procedure ShowWorkspace String sSws
        String[] asRecent
        Integer iItem
        Handle hoField
        Move (oWorkspace_fm(oWorkspaceHost(Self))) to hoField
        Get RecentWith of oBuilderSettings (RecentWorkspaces(oBuilderSettings)) sSws CI_BuilderRecentMost to asRecent
        Send Combo_Delete_Data of hoField
        For iItem from 0 to (SizeOfArray(asRecent) - 1)
            If (Lowercase(asRecent[iItem]) = Lowercase(Trim(sSws)) or vFilePathExists(asRecent[iItem]) <> 0) Begin
                Send Combo_Add_Item of hoField asRecent[iItem]
            End
        Loop
        Send ShowValue of hoField (Trim(sSws))
    End_Procedure

    // The workspace in the field, analyzed; False when there is none or it could not be read (the report says why).
    Function AnalyzeWorkspace Returns Boolean
        tBuilderWorkspace WS
        tBuilderResult Analysis
        tBuilderLeftStub[] aNoLeft
        tBuilderRunDay RunDay NoRunDay
        String[] asNone asDone
        String sSws sSettings
        Integer iSeconds iMoved
        Boolean bSaved
        DateTime dtStart

        Get psShown of (oWorkspace_fm(oWorkspaceHost(Self))) to sSws
        Move (Trim(sSws)) to sSws
        If (sSws = "") Begin
            Send FTInfoBox "Choose a workspace first: the .sws file of the workspace to analyze." "Analyze"
            Function_Return False
        End
        // The run panel shows the files read, and how long it took the last time (saved per workspace)
        Get UserSettingNumber of oBuilderSettings ("AnalyzeSeconds " + sSws) 0 to iSeconds
        Send ShowRunStep of oBuilderRunPanel "Analyze" ("Analyzing " + Right(sSws, (Length(sSws) - RightPos("\", sSws))) + "...") ;
            (If((iSeconds > 0), ("The last time it took " + DurationText(oBuilder, iSeconds)), ""))
        Set phoRunPanel of oBuilder to oBuilderRunPanel
        Send Cursor_Wait of Cursor_Control
        Move (CurrentDateTime()) to dtStart
        Get ReadWorkspace of oBuilder sSws to WS
        // an Add more tests round whose AI tool finished while no builder ran counts in this analysis
        Send MarkLeftRound of oAISession WS sSws
        Get Analyze of oBuilder WS to Analysis
        If (WS.sError = "") Begin
            Send SaveUserSettingNumber of oBuilderSettings ("AnalyzeSeconds " + sSws) (SpanTotalSeconds(CurrentDateTime() - dtStart))
        End
        Set phoRunPanel of oBuilder to 0
        Send Cursor_Ready of Cursor_Control
        If (sSws <> psAnalyzed(oSteps)) Begin
            Set pasTestResults to asNone
            Send ForgetLastRun of oSteps
        End
        Send TakeAnalysis of oSteps sSws Analysis
        // The test run this analysis follows goes into the workspace's record: ShowReport shows it as Progress
        Get pRunDay of oSteps to RunDay
        If (RunDay.iTests > 0) Begin
            Set pRunDay of oSteps to NoRunDay
            Get SaveRunDay of oBuilder Analysis RunDay to bSaved
        End
        // Up to 1.3.0 the workspace's choices were in the registry: they move into its settings file, the first time
        If (WS.sError = "") Begin
            Get WorkspaceSettingsFile to sSettings
            Get MoveOldWorkspaceSettings of oBuilderSettings sSettings Analysis.WS.sSwsFile to iMoved
        End
        // Where Write test stubs writes, known from the analysis on
        If (WS.sError = "") Begin
            Send ShowValue of (oOutput_fm(oViewHost(Self))) (StubFolder(oBuilder, WS.sHome))
        End
        Send RefreshKeepTests
        Send RefreshConnections
        Send RefreshAlsoRun
        // The choices under button 2 say how many new stubs each writes: the methods that get none, first
        Send RefreshNoStubNames
        Set pbPickTop to True
        Send RefreshTopChoices
        Set pbPickTop to False
        Send RefreshNewStubs
        // An AI tool's summary in AIDone.txt that no builder read: the builder that started the tool was closed and
        // started again while the tool worked, and only the one that starts a tool watches for the file (2026-12-23).
        // It goes at the top of the report, and the Instructions line says the tool has finished.
        If (WS.sError = "") Begin
            Get LeftAIDoneLines of oBuilder (StubFolder(oBuilder, WS.sHome)) "The AI tool" to asDone
        End
        If (SizeOfArray(asDone) > 0) Begin
            Set psAIStarted of oSteps to "The AI tool was started by this program before."
            Set psAIFinished of oSteps to "The AI tool has finished, and what it says it did is at the top of the report."
            Send TakeLeftDone of oAISession sSws
        End
        Send ForgetNotice of oAISession sSws
        // The stubs the AI tool left (LeftStubsOf): those with a // Left: line, and - once the AI tool step 3 started to
        // fill in stubs has finished - those it was given that still have a TODO. Button 3 does not count them, and
        // 'Stubs left...' shows them.
        Set paLeftStubs of oSteps to aNoLeft
        If (WS.sError = "") Begin
            If (UserSettingNumber(oBuilderSettings, (CS_BuilderAIGivenEnded + " " + sSws), 0) = 1) Begin
                Set paLeftStubs of oSteps to (LeftStubsOf(oBuilder, AIGivenStubs(oAISession, sSws), StubsOnRiskList(oBuilder, Analysis, PendingStubs(oBuilder, Analysis.asFiles))))
            End
            Else Begin
                Set paLeftStubs of oSteps to (LeftStubsOf(oBuilder, asNone, PendingStubs(oBuilder, Analysis.asFiles)))
            End
        End
        Send UpdateSteps
        Send ShowReport
        If (SizeOfArray(asDone) > 0) Begin
            Send SetReportText (StrJoinFromArray(asDone, (Character(13) + Character(10))) + Character(13) + Character(10) + psReportText(Self))
        End
        // Closed once the report shows: it takes a moment too
        Send Stop_StatusPanel of oBuilderRunPanel
        // Filelist.cfg, now that the tool has finished: put back when this program started the tool, else asked about
        If (SizeOfArray(asDone) > 0) Begin
            If (IsWorkspace(oAISession, sSws)) Begin
                Send FilelistAfterAI
            End
            Send AskFilelistLeft WS.sFilelist
        End
        If (WS.sError <> "") Begin
            Function_Return False
        End
        Send SaveUserSettingText of oBuilderSettings CS_BuilderWorkspace sSws
        Send SaveRecentWorkspace of oBuilderSettings sSws
        Send ShowWorkspace sSws
        Send OfferOldFolderRemoval
        Function_Return True
    End_Function

    // Whether the workspace in the field is analyzed and could be read - analyzed first when it is not. Every step but
    // 1. Analyze starts with it.
    Function WorkspaceIsAnalyzed Returns Boolean
        tBuilderResult Analysis
        String sSws
        Get psShown of (oWorkspace_fm(oWorkspaceHost(Self))) to sSws
        If (Trim(sSws) <> psAnalyzed(oSteps) or psAnalyzed(oSteps) = "") Begin
            Function_Return (AnalyzeWorkspace(Self))
        End
        Get pResult of oSteps to Analysis
        Function_Return (Analysis.WS.sError = "")
    End_Function

    // The builder's folder of version 1.2 and earlier, <home>\DFUnitTestBuilder\, removed after a Yes - only when
    // nothing in it is needed (cTestBuilder's OldFolderWhyKept): the folder was renamed DFUnitTests on 2026-12-10, and
    // the old one stayed behind with stubs never filled in (2026-12-17). To the Recycle Bin. Asked once for the
    // workspace: a No is kept (CS_BuilderOldFolderSetting), and the report still names the folder.
    Procedure OfferOldFolderRemoval
        tBuilderResult Analysis
        tRFSearchResult[] aFiles
        String sShown sCRLF
        Integer iAnswer iSaved
        Boolean bGone

        Get pResult of oSteps to Analysis
        If (Analysis.sOldFolder = "" or Analysis.sOldFolderKept <> "") Begin
            Procedure_Return
        End
        Get WorkspaceNumber CS_BuilderOldFolderSetting 0 to iSaved
        If (iSaved <> 0) Begin
            Procedure_Return
        End
        Move (rfFileSearchRecursive((Analysis.sOldFolder + "*.*"), DIRMODE_FILES_ONLY, False)) to aFiles
        Get ShownPath of (phoCoverage(oBuilder)) Analysis.sOldFolder Analysis.WS.sHome to sShown
        Move (Character(13) + Character(10)) to sCRLF
        Get FTYesNoBox ("The workspace has a folder left over from the builder's version 1.2 and earlier: " + sShown + ", with " + String(SizeOfArray(aFiles)) + If((SizeOfArray(aFiles) = 1), " file", " files") + ". The builder works in " + CS_BuilderFolder + "\ now." + sCRLF + sCRLF + ;
            "Nothing in it is needed: each test stub in it is not filled in, or the workspace's tests have a test of its name; the other files are the builder's own report, AGENTS.md and CLAUDE.md." + sCRLF + sCRLF + ;
            "Remove the folder now?" + sCRLF + sCRLF + ;
            "Yes: the folder goes to the Recycle Bin, with all in it." + sCRLF + sCRLF + ;
            "No: it stays. You are not asked again for this workspace; the report still names it.") "Analyze" MB_DEFBUTTON1 to iAnswer
        If (iAnswer <> MBR_Yes) Begin
            Send SaveWorkspaceNumber CS_BuilderOldFolderSetting 2
            Procedure_Return
        End
        Get RemoveOldFolder of oBuilder Analysis.sOldFolder to bGone
        If (bGone = False) Begin
            Send FTInfoBox (sShown + " could not be removed: a file in it may be open in another program. Remove it yourself, or try again at the next Analyze.") "Analyze"
            Procedure_Return
        End
        Send SaveWorkspaceNumber CS_BuilderOldFolderSetting 1
        Move "" to Analysis.sOldFolder
        Set pResult of oSteps to Analysis
        Send ShowReport
    End_Procedure

    // Step 2 for a workspace with a test program, or of an earlier release than DataFlex 26: the report, and a test stub
    // for each of the riskiest methods the choice under the button covers - into the kept tests' Stubs folder when the
    // workspace keeps its tests there (KeepTestsWanted), else into the folder replaced at each run.
    Procedure WriteTestStubs
        tBuilderResult Analysis
        String[] asLog
        String sFolder sProgram sKept sRoot
        Integer iTop iAdded iPromoted iKeepSaved
        Boolean bOk bKeep bMoved bFolders

        If (WorkspaceIsAnalyzed(Self) = False) Begin
            Procedure_Return
        End
        Get pResult of oSteps to Analysis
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
                // 1: kept by the answer saved - under New stubs go, say - so KeepTestsWanted asks nothing
                Get WorkspaceNumber CS_BuilderKeepTestsSetting 0 to iKeepSaved
                Get KeepTestsWanted Analysis sRoot to bKeep
                If (bKeep) Begin
                    // the folders not named yet, and code that breaks once they are: asked first (not when
                    // KeepTestsWanted asked just now - its question names that code)
                    If (iKeepSaved = 1) Begin
                        // the Get form: KeptFoldersWanted is defined further down, and a call as a function did not
                        // compile (Error 4367) - so these lines were left commented out, and the question never asked
                        Get KeptFoldersWanted Analysis to bFolders
                        If (bFolders = False) Begin
                            Procedure_Return
                        End
                    End
                    Get KeptTestsFolder of oBuilder Analysis.WS.sHome to sKept
                End
            End
        End
        // Kept tests: DFUnitTests and its Stubs folder among the workspace's source folders; the tests it had before
        // moved there (asked once); the stubs filled in since the last run moved up
        If (sKept <> "") Begin
            Get AddKeptTestsToSws of oBuilder Analysis.WS (&asLog) to bOk
            If (bOk = False) Begin
                Send ShowBuilderResult "Write test stubs" (StrJoinFromArray(asLog, (Character(13) + Character(10))))
                Procedure_Return
            End
            Get MoveExistingTests Analysis sProgram sRoot (&asLog) to bMoved
            If (bMoved) Begin
                // the files are elsewhere now, and the workspace file names the new folders
                Set psAnalyzed of oSteps to ""
                If (AnalyzeWorkspace(Self) = False) Begin
                    Procedure_Return
                End
                Get pResult of oSteps to Analysis
            End
            Get PromoteFilledStubs of oBuilder Analysis sRoot (&asLog) to iPromoted
        End
        Set psKeptTestsFolder of oBuilder to sKept
        // The run panel shows the stubs written: hundreds of them take a while
        Get TopCount of oBuilder Analysis (TopWanted(oSteps)) to iTop
        Send ShowRunStep of oBuilderRunPanel "Write test stubs" ("Writing the stubs of the " + String(iTop) + " riskiest methods...") sFolder
        Set phoRunPanel of oBuilder to oBuilderRunPanel
        Send Cursor_Wait of Cursor_Control
        // The last run's stubs are cleared - unless the test program compiles them (KeepsTests)
        Get SaveRun of oBuilder Analysis (TopWanted(oSteps)) True sFolder (sKept = "" and KeepsTests(oBuilder, Analysis.WS) = False) (&asLog) to bOk
        If (bOk) Begin
            Send ShowRunProgress of oBuilderRunPanel 0 1000 ("Writing " + CS_BuilderAgentsFile)
            Get WriteAgentFiles of oBuilder Analysis (TopWanted(oSteps)) sFolder sProgram (&asLog) to bOk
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
        Send ShowValue of (oOutput_fm(oViewHost(Self))) (If((sKept <> ""), sKept, sFolder))
        // Kept tests are in the test program already: nothing to copy in - the stubs wait to be filled in. The stubs the
        // AI tool left stay left (paLeftStubs): the new ones are what '3. Fill in stubs' is for now.
        If (bOk and sKept <> "") Begin
            Set piPendingStubs of oSteps to -1
        End
        Else If (bOk) Begin
            Set psStubsWritten of oSteps to sFolder
            Set piWrittenTop of oSteps to iTop
        End
        Send RefreshNoStubNames
        Send RefreshTopChoices
        Send RefreshNewStubs
        Send UpdateSteps
        // A window to resize: a run for every method writes a line for each of hundreds of files
        Send ShowBuilderResult "Write test stubs" (StrJoinFromArray(asLog, (Character(13) + Character(10))) + Character(13) + Character(10) + Character(13) + Character(10) + "Folder: " + If((sKept <> ""), sKept, sFolder))
    End_Procedure

    // The test program sProgram compiled and its tests run, the run panel showing sStep; aFailures gets the failed
    // tests (LastRunFailures) and iTests how many ran. False when it did not compile, or ran without results.
    Function CompileAndRunTests tBuilderResult Analysis String sProgram String sStep String[] ByRef asLog tBuilderTestFailure[] ByRef aFailures Integer ByRef iTests Returns Boolean
        String sResults
        Boolean bOk

        Set piExpectedBuildSeconds of oBuilder to (UserSettingNumber(oBuilderSettings, ("BuildSeconds " + sProgram), 0))
        Set piExpectedTestSeconds  of oBuilder to (UserSettingNumber(oBuilderSettings, ("TestSeconds " + sProgram), 0))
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
        String sCRLF sList sKept
        Integer iSaved iAnswer iItem iTestsBefore iTestsAfter iMoved iBack
        Boolean bOk

        If (sProgram = "" or sRoot = "") Begin
            Function_Return False
        End
        Get WorkspaceNumber CS_BuilderMoveTestsSetting 0 to iSaved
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
            Send SaveWorkspaceNumber CS_BuilderMoveTestsSetting 2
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
        Send SaveWorkspaceNumber CS_BuilderMoveTestsSetting 1

        // after: the same tests, from their new folder
        Get CompileAndRunTests Analysis sProgram "After the move" (&asLog) (&aAfter) (&iTestsAfter) to bOk
        Send Cursor_Ready of Cursor_Control
        If (bOk = False) Begin
            Get FTYesNoBox ("After the move the test program does not compile or run (the log says why). Move every test file back to where it was?") "Move the existing tests" MB_DEFBUTTON1 to iAnswer
            If (iAnswer = MBR_Yes) Begin
                Get MoveTestFilesBack of oBuilder asFrom asTo asNone (&asLog) to iBack
                Send SaveWorkspaceNumber CS_BuilderMoveTestsSetting 0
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
                "For example, a test that reads a file beside it no longer finds it. Move these back to where they were?") "Move the existing tests" MB_DEFBUTTON1 to iAnswer
            If (iAnswer = MBR_Yes) Begin
                Get MoveTestFilesBack of oBuilder asFrom asTo asBroken (&asLog) to iBack
            End
        End
        Else Begin
            Move ("The tests ran before and after the move: " + String(iTestsBefore) + " then " + String(iTestsAfter) + ", none failing that passed before.") to asLog[SizeOfArray(asLog)]
        End
        Function_Return True
    End_Function

    // The analysed workspace's settings file, where its choices are saved: DFUnitTests\DFUnitTestBuilder.json
    // (cBuilderSettings). "" before an analysis.
    Function WorkspaceSettingsFile Returns String
        tBuilderResult Analysis
        If (psAnalyzed(oSteps) = "") Begin
            Function_Return ""
        End
        Get pResult of oSteps to Analysis
        If (Analysis.WS.sSwsFile = "" or Analysis.WS.sHome = "") Begin
            Function_Return ""
        End
        Function_Return (StubFolder(oBuilder, Analysis.WS.sHome) + CS_BuilderSettingsFile)
    End_Function

    // The analysed workspace's choice sName (CS_BuilderKeepTestsSetting and the others), from its settings file
    // (WorkspaceSettingsFile): iDefault before an analysis, or when none is saved.
    Function WorkspaceNumber String sName Integer iDefault Returns Integer
        Function_Return (SettingNumber(oBuilderSettings, WorkspaceSettingsFile(Self), sName, iDefault))
    End_Function

    Function WorkspaceText String sName String sDefault Returns String
        Function_Return (SettingText(oBuilderSettings, WorkspaceSettingsFile(Self), sName, sDefault))
    End_Function

    // A choice saved for the analysed workspace, in its settings file; nothing is saved before an analysis.
    Procedure SaveWorkspaceNumber String sName Integer iValue
        Send SaveSettingNumber of oBuilderSettings (WorkspaceSettingsFile(Self)) sName iValue
    End_Procedure

    Procedure SaveWorkspaceText String sName String sValue
        Send SaveSettingText of oBuilderSettings (WorkspaceSettingsFile(Self)) sName sValue
    End_Procedure

    // The box under '4. Run tests' offers the analysed workspace's test groups that run only when asked for, and shows its saved
    // choice; the builder runs those groups too (pasAlsoRunGroups).
    Procedure RefreshAlsoRun
        tBuilderResult Analysis
        String[] asGroups
        String sSaved sChoice
        Integer iItem iCount

        Get pResult of oSteps to Analysis
        Get OnRequestTestGroups of oBuilder Analysis (ExistingTestProgram(oBuilder, Analysis)) to asGroups
        Set pasOnRequestGroups of oSteps to asGroups
        Get WorkspaceText CS_BuilderAlsoRunSetting "" to sSaved
        Get AlsoRunChoiceNow of oSteps sSaved to sSaved
        Set pbFillingAlsoRun to True
        Send Combo_Delete_Data of (oAlsoRun_cf(oViewHost(Self)))
        Send Combo_Fill_List of (oAlsoRun_cf(oViewHost(Self)))
        // the first item: the usual tests only - or, with no group to offer, why the box is greyed out
        Move (Combo_Value((oAlsoRun_cf(oViewHost(Self))), 0)) to sChoice
        Get Combo_Item_Count of (oAlsoRun_cf(oViewHost(Self))) to iCount
        For iItem from 0 to (iCount - 1)
            // the letter case left aside: a group saved before 2026-12-29 is in small letters
            If (Lowercase(Combo_Value((oAlsoRun_cf(oViewHost(Self))), iItem)) = Lowercase(sSaved)) Begin
                Move (Combo_Value((oAlsoRun_cf(oViewHost(Self))), iItem)) to sChoice
            End
        Loop
        Send ShowValue of (oAlsoRun_cf(oViewHost(Self))) sChoice
        Set pbFillingAlsoRun to False
        Set pasAlsoRunGroups of oBuilder to (AlsoRunGroups(oSteps, sChoice))
    End_Procedure

    // ---- Database: the connections file the tests log in with (2026-12-27) -----------------------------------------

    // Database shows the connections file chosen for the analysed workspace's tests, and the builder passes it to the
    // test program (psConnectionsFile: dfconnid=<file>).
    Procedure RefreshConnections
        String sFile
        Get WorkspaceText CS_BuilderConnectionsSetting "" to sFile
        Set psConnectionsFile of oBuilder to sFile
        Send ShowValue of (oDatabase_fm(oDatabaseHost(Self))) sFile
        Send UpdateOptions
    End_Procedure

    // sFile made the tests' connections file, saved for the workspace - after a warning, when it points at the
    // application's own database (SameDatabaseWarning), that the user can say No to. True when it was taken.
    Function UseConnectionsFile String sFile Returns Boolean
        tBuilderResult Analysis
        String sWarning sCRLF
        Integer iAnswer
        Get pResult of oSteps to Analysis
        Move (Character(13) + Character(10)) to sCRLF
        Get SameDatabaseWarning of oBuilder Analysis.WS sFile to sWarning
        If (sWarning <> "") Begin
            Get FTYesNoBox (sWarning + sCRLF + sCRLF + "Use this connections file for the tests anyway?") "Connections file" MB_DEFBUTTON2 to iAnswer
            If (iAnswer <> MBR_Yes) Begin
                Function_Return False
            End
        End
        Send SaveWorkspaceText CS_BuilderConnectionsSetting sFile
        Send RefreshConnections
        Function_Return True
    End_Function

    // What to know about the tests' connections file sFile once it is chosen: that it keeps a password, so it must not
    // be committed. "" when there is nothing to say.
    Function ConnectionsFileNote String sFile Returns String
        If (ConnectionsFileHasPassword(oBuilder, sFile)) Begin
            Function_Return ("The connections file " + sFile + " keeps a password. Do not commit it: when the workspace is in a git repository, add the file's name to its .gitignore. A Windows login (trusted_connection=yes) needs no password in the file.")
        End
        Function_Return ""
    End_Function

    // Choose...: a connections file for the tests
    Procedure ChooseConnectionsFile
        tBuilderResult Analysis
        String sFile sFolder sNote
        Boolean bTaken
        Get pResult of oSteps to Analysis
        Get psConnectionsFile of oBuilder to sFile
        Move (If((sFile <> ""), Left(sFile, RightPos("\", sFile)), StubFolder(oBuilder, Analysis.WS.sHome))) to sFolder
        Move (vSelect_File("Connections files (*.ini)|*.ini", "Choose the connections file for the tests", sFolder)) to sFile
        If (sFile = "") Begin
            Procedure_Return
        End
        Get UseConnectionsFile sFile to bTaken
        If (bTaken) Begin
            Get ConnectionsFileNote sFile to sNote
            If (sNote <> "") Begin
                Send FTInfoBox sNote "Connections file"
            End
        End
    End_Procedure

    // Copy DFConnId.ini...: the application's own connections file copied into the builder's folder and chosen for the
    // tests; the user changes the database name in it to a test database - it opens in the editor for .ini files.
    Procedure MakeTestConnectionsFile
        tBuilderResult Analysis
        String sApp sCopy sCRLF sNote
        Integer iAnswer iFailed
        Boolean bVoid bTaken
        Get pResult of oSteps to Analysis
        Move (Character(13) + Character(10)) to sCRLF
        Get AppConnectionsFile of oBuilder Analysis.WS to sApp
        If (sApp = "" or vFilePathExists(sApp) = 0) Begin
            Send FTInfoBox ("The workspace has no connections file of its own to copy: there is no " + CS_BuilderConnectionsIni + " beside its Filelist.cfg. Click 'Choose...' to pick one.") "Copy DFConnId.ini"
            Procedure_Return
        End
        Move (StubFolder(oBuilder, Analysis.WS.sHome) + CS_BuilderConnectionsIni) to sCopy
        If (vFilePathExists(sCopy)) Begin
            Get FTYesNoBox (sCopy + " is there already. Replace it with a new copy of " + sApp + "?" + sCRLF + sCRLF + "No: it is chosen for the tests as it is.") "Copy DFConnId.ini" MB_DEFBUTTON2 to iAnswer
            If (iAnswer = MBR_Yes) Begin
                Move (rfDeleteFile(sCopy)) to bVoid
            End
        End
        If (vFilePathExists(sCopy) = 0) Begin
            Move (rfDirectoryCreateEx(StubFolder(oBuilder, Analysis.WS.sHome), False)) to bVoid
            Move (vCopyFile(sApp, sCopy)) to iFailed
            If (vFilePathExists(sCopy) = 0) Begin
                Send FTInfoBox (sApp + " could not be copied to " + sCopy + ".") "Copy DFConnId.ini"
                Procedure_Return
            End
            // the copy points at the application's database until the user changes it: chosen without the warning
            Send SaveWorkspaceText CS_BuilderConnectionsSetting sCopy
            Send RefreshConnections
            Get ConnectionsFileNote sCopy to sNote
            Send FTInfoBox ("The application's connections file was copied to " + sCopy + ", and the tests log in with the copy." + sCRLF + sCRLF + ;
                "It still points at the application's own database. Change the database name in it (DATABASE= on each connection= line) to a test database before the tests run: the tests save, change and delete records. The copy opens now, to change." + ;
                If((sNote <> ""), (sCRLF + sCRLF + sNote), "")) "Copy DFConnId.ini"
            Send vShellExecute "open" sCopy "" ""
            Procedure_Return
        End
        Get UseConnectionsFile sCopy to bTaken
    End_Procedure

    // Test connection: the test program logs in with the chosen connections file and says how it went
    // (CheckDatabaseLogin) - the login added to it first when it has none (AddDatabaseLogin), and compiled.
    Procedure TestDatabaseLogin
        tBuilderResult Analysis
        String[] asLog asLines
        String sProgram sFile sCRLF sText sWarning sNote
        Integer iAnswer iItem
        Boolean bOk

        Move (Character(13) + Character(10)) to sCRLF
        Get pResult of oSteps to Analysis
        Get psConnectionsFile of oBuilder to sFile
        If (sFile = "") Begin
            Send FTInfoBox "Choose the connections file for the tests first: click 'Choose...' or 'Copy DFConnId.ini...'." "Test connection"
            Procedure_Return
        End
        Get ExistingTestProgram of oBuilder Analysis to sProgram
        If (sProgram = "") Begin
            Send FTInfoBox "The workspace has no test program yet: set one up with '2. Set up test program...' first." "Test connection"
            Procedure_Return
        End
        If (HasDatabaseLogin(oBuilder, sProgram) = False) Begin
            Get FTYesNoBox ("The test program, " + sProgram + ", has no database login yet. Add it?" + sCRLF + sCRLF + ;
                "Yes: " + CS_BuilderDatabaseInc + " is written beside it, and a cConnection object with DataFlex's login dialog is added to its application object. The test program then logs in only with the connections file chosen here, and a test that needs the database can skip itself when the login fails.") "Test connection" MB_DEFBUTTON1 to iAnswer
            If (iAnswer <> MBR_Yes) Begin
                Procedure_Return
            End
            Get AddDatabaseLogin of oBuilder Analysis sProgram (&asLog) to bOk
            If (bOk = False) Begin
                Send FTInfoBox (StrJoinFromArray(asLog, sCRLF)) "Test connection"
                Procedure_Return
            End
        End
        Set phoRunPanel of oBuilder to oBuilderRunPanel
        Send ShowRunStep of oBuilderRunPanel "Test connection" ("Compiling the test program, " + TestProgramExe(oBuilder, sProgram) + " (df-cli)...") ""
        Get BuildTestProgram of oBuilder Analysis sProgram (&asLog) to bOk
        If (bOk) Begin
            Send ShowRunStep of oBuilderRunPanel "Test connection" ("Logging in with " + sFile + "...") ""
            Get CheckDatabaseLogin of oBuilder Analysis sProgram sFile (&asLog) to asLines
        End
        Set phoRunPanel of oBuilder to 0
        Send Stop_StatusPanel of oBuilderRunPanel
        If (SizeOfArray(asLines) = 0) Begin
            Send FTInfoBox ("The connection could not be tested." + sCRLF + sCRLF + StrJoinFromArray(asLog, sCRLF)) "Test connection"
            Procedure_Return
        End
        If (Trim(asLines[0]) = "OK") Begin
            Move ("The test program logged in with " + sFile + ":") to sText
        End
        Else Begin
            Move ("The test program could not log in with " + sFile + ":") to sText
        End
        For iItem from 1 to (SizeOfArray(asLines) - 1)
            If (Trim(asLines[iItem]) <> "") Begin
                Move (sText + sCRLF + sCRLF + asLines[iItem]) to sText
            End
        Loop
        Get SameDatabaseWarning of oBuilder Analysis.WS sFile to sWarning
        If (sWarning <> "") Begin
            Move (sText + sCRLF + sCRLF + "Warning: " + sWarning) to sText
        End
        Get ConnectionsFileNote sFile to sNote
        If (sNote <> "") Begin
            Move (sText + sCRLF + sCRLF + sNote) to sText
        End
        Send FTInfoBox sText "Test connection"
    End_Procedure

    // New stubs go shows the analysed workspace's saved answer.
    Procedure RefreshKeepTests
        Integer iSaved
        Get WorkspaceNumber CS_BuilderKeepTestsSetting 0 to iSaved
        Send ShowValue of (oKeepTests_cf(oViewHost(Self))) (If((iSaved = 1), CS_BuilderKeepYes, If((iSaved = 2), CS_BuilderKeepNo, CS_BuilderKeepAsk)))
    End_Procedure

    // The kept tests' two folders as the questions name them: "DFUnitTests and DFUnitTests\Stubs".
    Function KeptFoldersShown Returns String
        Function_Return (CS_BuilderFolder + " and " + CS_BuilderFolder + "\" + CS_BuilderStubsFolder)
    End_Function

    // What a question says before the kept tests' folders are added to the workspace file of Analysis, when its code
    // takes its list of source folders as one folder (FolderListWarningLines), ending in an empty line; "" when
    // nothing is to be added (KeptFoldersMissing), or no code breaks.
    Function KeptFoldersWarning tBuilderResult Analysis Returns String
        String[] asWarning
        String sCRLF

        If (KeptFoldersMissing(oBuilder, Analysis.WS) = False) Begin
            Function_Return ""
        End
        Get FolderListWarningLines of oBuilder Analysis (KeptFoldersShown(Self)) to asWarning
        If (SizeOfArray(asWarning) = 0) Begin
            Function_Return ""
        End
        Move (Character(13) + Character(10)) to sCRLF
        Function_Return (StrJoinFromArray(asWarning, sCRLF) + sCRLF + sCRLF)
    End_Function

    // Yes, when the kept tests' folders are to be added to the workspace file of Analysis although its code takes
    // its list of source folders as one folder (KeptFoldersWarning) - asked for a workspace that keeps its tests by
    // the choice under New stubs go, which KeepTestsWanted does not ask about. True, unasked, when nothing is to be
    // added or no code breaks.
    Function KeptFoldersWanted tBuilderResult Analysis Returns Boolean
        String sCRLF sWarning
        Integer iAnswer

        Get KeptFoldersWarning Analysis to sWarning
        If (sWarning = "") Begin
            Function_Return True
        End
        Move (Character(13) + Character(10)) to sCRLF
        Get FTYesNoBox ("Add " + KeptFoldersShown(Self) + " to the workspace's source folders now?" + sCRLF + sCRLF + ;
            "New stubs go says to keep the tests there, and the workspace file (" + Analysis.WS.sSwsFile + ") does not name those folders yet." + sCRLF + sCRLF + ;
            sWarning + ;
            "Yes: the folders are added - the old file kept beside it - and the stubs are written." + sCRLF + sCRLF + ;
            "No: nothing is written. Fix that code first, or choose '" + CS_BuilderKeepNo + "' under New stubs go.") "Write test stubs" MB_DEFBUTTON2 to iAnswer
        Function_Return (iAnswer = MBR_Yes)
    End_Function

    // Whether the workspace of Analysis keeps its tests in the builder's folder (KeptTestsFolder): asked once per
    // workspace, the answer saved. Yes: the stubs are written to its Stubs folder and stay, both folders are added
    // to the workspace file, and the root fixture sRoot gets a Use line for each test file. No: the stubs go to the
    // Stubs folder, replaced at each run, to be copied into the test program by hand. When the workspace's code
    // takes its list of source folders as one folder, the question names those places (KeptFoldersWarning).
    Function KeepTestsWanted tBuilderResult Analysis String sRoot Returns Boolean
        String sCRLF sWarning
        Integer iSaved iAnswer

        Get WorkspaceNumber CS_BuilderKeepTestsSetting 0 to iSaved
        If (iSaved <> 0) Begin
            Function_Return (iSaved = 1)
        End
        // a test program the builder set up lives in that folder already: nothing to ask
        If (Lowercase(Left(sRoot, Length(KeptTestsFolder(oBuilder, Analysis.WS.sHome)))) = Lowercase(KeptTestsFolder(oBuilder, Analysis.WS.sHome))) Begin
            Send SaveWorkspaceNumber CS_BuilderKeepTestsSetting 1
            Send RefreshKeepTests
            Function_Return True
        End
        Move (Character(13) + Character(10)) to sCRLF
        Get KeptFoldersWarning Analysis to sWarning
        Get FTYesNoBox ("Keep the unit tests in " + KeptTestsFolder(oBuilder, Analysis.WS.sHome) + "?" + sCRLF + sCRLF + ;
            "Yes: every test file goes there. New stubs are written to " + NewStubsFolder(oBuilder, Analysis.WS.sHome) + " and stay - a new run never removes or replaces them. Once a stub file is filled in, Run tests moves it up, into the test file of the same name when there is one. Both folders are added to the workspace's source folders (" + Analysis.WS.sSwsFile + ", the old file kept beside it), and " + sRoot + " gets a Use line for each test file, so the test program runs them at once. You are asked next whether to move the tests the workspace has already." + sCRLF + sCRLF + ;
            "No: the stubs are written to " + NewStubsFolder(oBuilder, Analysis.WS.sHome) + ", replaced at each run, and you copy the ones you want into the test program yourself." + sCRLF + sCRLF + ;
            sWarning + ;
            "The answer is kept for this workspace: change it under New stubs go.") "Write test stubs" (If((sWarning = ""), MB_DEFBUTTON1, MB_DEFBUTTON2)) to iAnswer
        Send SaveWorkspaceNumber CS_BuilderKeepTestsSetting (If((iAnswer = MBR_Yes), 1, 2))
        Send RefreshKeepTests
        Function_Return (iAnswer = MBR_Yes)
    End_Function

    // Yes, when DFUnit - missing from the workspace as iState says (DFUnitState) - is to be installed now. sIntro
    // opens the question; sNo says, as a whole sentence, what happens on No. Each answer says what it does, step by
    // step. A package the workspace file names already, on a computer without df-cli, is not asked about: only the
    // Studio can install it, and it does so by itself.
    Function AskInstallDFUnit Integer iState String sIntro String sNo Returns Boolean
        tBuilderResult Analysis
        String sCRLF sWhat sYes sFolder
        Integer iAnswer
        Boolean bDfCli

        Move (Character(13) + Character(10)) to sCRLF
        // a workspace of an earlier release (an INI .sws): DFUnit is fetched with git, as a library (InstallDFUnitIni)
        Get pResult of oSteps to Analysis
        If (Analysis.WS.bIni) Begin
            Get DFUnitIniFolder of oBuilder Analysis.WS to sFolder
            If (iState = CI_DFUnitNotInstalled) Begin
                Move ("The workspace file names DFUnit as a library, but " + sFolder + " does not have it.") to sWhat
            End
            Else Begin
                Move "The workspace does not have DFUnit - neither as a library nor in its source folders." to sWhat
            End
            If (AIToolFile(oBuilder, "git") <> "") Begin
                Move ("Yes: git fetches RDC DFUnit " + CS_BuilderDFUnitVersion + " from GitHub (" + CS_BuilderDFUnitPage + ") into " + sFolder + If((iState = CI_DFUnitNone), (", and the workspace file names it as a library, " + DFUnitIniLibrary(oBuilder, Analysis.WS.sDfVersion)), "") + ". That can take a minute.") to sYes
            End
            Else Begin
                Move ("Yes: you are told how to get it - git is not on this computer, so it cannot be fetched from here. Download RDC DFUnit " + CS_BuilderDFUnitVersion + " from " + CS_BuilderDFUnitPage + " and unpack it into " + sFolder + ".") to sYes
            End
            Get FTYesNoBox (sIntro + sWhat + sCRLF + sCRLF + "Get DFUnit now?" + sCRLF + sCRLF + ;
                sYes + sCRLF + sCRLF + ;
                "No: " + sNo) "Install DFUnit" MB_DEFBUTTON1 to iAnswer
            Function_Return (iAnswer = MBR_Yes)
        End
        Move (DfCliFile(oBuilder) <> "") to bDfCli
        If (iState = CI_DFUnitNotInstalled and bDfCli = False) Begin
            Function_Return False
        End

        If (iState = CI_DFUnitNotInstalled) Begin
            Move "The workspace file names DFUnit, but DFUnit is not installed: the workspace's DfPkg folder does not have it." to sWhat
            Move ("Yes: DataFlex's df-cli installs RDC DFUnit " + CS_BuilderDFUnitVersion + " (" + CS_BuilderDFUnitPage + ") into the workspace now.") to sYes
        End
        Else If (bDfCli) Begin
            Move "The workspace does not have DFUnit - neither as a library nor as a package." to sWhat
            Move ("Yes: RDC DFUnit " + CS_BuilderDFUnitVersion + " (" + CS_BuilderDFUnitPage + ") is added to the workspace file, and DataFlex's df-cli installs it into the workspace now.") to sYes
        End
        Else Begin
            Move "The workspace does not have DFUnit - neither as a library nor as a package." to sWhat
            Move ("Yes: RDC DFUnit " + CS_BuilderDFUnitVersion + " (" + CS_BuilderDFUnitPage + ") is added to the workspace file. It cannot be installed now - DataFlex's df-cli.exe is not on this computer - so the Studio installs it the next time it opens the workspace.") to sYes
        End
        If (bDfCli) Begin
            Move (sYes + " If this computer does not have DFUnit yet, df-cli downloads it from GitHub first. That can take a minute.") to sYes
        End

        Get FTYesNoBox (sIntro + sWhat + sCRLF + sCRLF + "Install DFUnit now?" + sCRLF + sCRLF + ;
            sYes + sCRLF + sCRLF + ;
            "No: " + sNo) "Install DFUnit" MB_DEFBUTTON1 to iAnswer
        Function_Return (iAnswer = MBR_Yes)
    End_Function

    // The coverage line added to the workspace's test program after a Yes, before '4. Run tests' compiles it: a
    // test program that records no coverage although its DFUnit can (TestProgramWithoutCoverage) - one written by
    // hand, or before DFUnit could - leaves every method looking untested, also those its tests call (2026-12-17: a
    // workspace's own test program of 2026-11-12, 80 tests passing, 0 methods tested). Asked once for the workspace:
    // a No is kept (CS_BuilderCoverageSetting), and the run's log still says the tests run without coverage. asLog
    // says what was added.
    Procedure OfferCoverageDefine tBuilderResult Analysis String[] ByRef asLog
        String sProgram sCRLF
        Integer iAnswer
        Boolean bOk

        If (WorkspaceNumber(Self, CS_BuilderCoverageSetting, 0) <> 0) Begin
            Procedure_Return
        End
        Get TestProgramWithoutCoverage of oBuilder Analysis to sProgram
        If (sProgram = "") Begin
            Procedure_Return
        End
        If (CanAddCoverageDefine(oBuilder, sProgram) = False) Begin
            Procedure_Return
        End
        Move (Character(13) + Character(10)) to sCRLF
        Send Stop_StatusPanel of oBuilderRunPanel
        Send Cursor_Ready of Cursor_Control
        Get FTYesNoBox ("The test program does not record which methods the tests call, so every method counts as not tested - also those its tests call. " + sProgram + " has no line 'Define DFUNIT_ENABLE_COVERAGE for 1' before 'Use DFUnit.pkg'; the workspace's DFUnit can record them." + sCRLF + sCRLF + ;
            "Add the line to the test program now?" + sCRLF + sCRLF + ;
            "Yes: the line goes into " + sProgram + ", above 'Use DFUnit.pkg' - nothing else in the file changes. The test program is compiled with it now, and the tests record which methods they call." + sCRLF + sCRLF + ;
            "No: the tests run without coverage, as before. You are not asked again for this workspace: to record coverage later, add the line yourself.") "Run tests" MB_DEFBUTTON1 to iAnswer
        Send Cursor_Wait of Cursor_Control
        Send ShowRunStep of oBuilderRunPanel "Run tests" "Getting ready to run the tests..." ""
        If (iAnswer <> MBR_Yes) Begin
            Send SaveWorkspaceNumber CS_BuilderCoverageSetting 2
            Procedure_Return
        End
        Get AddCoverageDefine of oBuilder sProgram (&asLog) to bOk
        If (bOk) Begin
            Send SaveWorkspaceNumber CS_BuilderCoverageSetting 1
        End
    End_Procedure

    // A DFUnit test program for the workspace, ready to build (cTestBuilder's SetUpTestProgram), after a Yes: it
    // changes the workspace file. DFUnit is installed too, after a Yes, when it is missing - also for a workspace that
    // has a test program already (EnsureDFUnit): one set up before DFUnit was installed, say.
    Procedure SetUpTestProgram
        tBuilderResult Analysis
        String[] asLog asWarning
        String sFolder sCRLF sExisting sNo sWarning
        Integer iResult iAnswer iState
        Boolean bInstall bOk

        Move (Character(13) + Character(10)) to sCRLF
        If (WorkspaceIsAnalyzed(Self) = False) Begin
            Procedure_Return
        End
        Get pResult of oSteps to Analysis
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
            If (iState = CI_DFUnitNotInstalled and DfCliFile(oBuilder) = "" and Analysis.WS.bIni = False) Begin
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
            Set psAnalyzed of oSteps to ""
            Send FTInfoBox (StrJoinFromArray(asLog, sCRLF) + sCRLF + sCRLF + "Next: if the workspace is open in the Studio, close it and open it again.") "Install DFUnit"
            // analyzed again at once, as after a setup
            Get AnalyzeWorkspace to bOk
            Procedure_Return
        End

        Get TestFolder of oBuilder Analysis.WS.sHome to sFolder
        // Code that takes the source folders as one folder breaks once the test folder is one of them: named first
        Get FolderListWarningLines of oBuilder Analysis CS_BuilderTestFolder to asWarning
        Move "" to sWarning
        If (SizeOfArray(asWarning) > 0) Begin
            Move (StrJoinFromArray(asWarning, sCRLF) + sCRLF + sCRLF) to sWarning
        End
        Get FTYesNoBox ("Set up a DFUnit test program for " + Analysis.WS.sName + "?" + sCRLF + sCRLF + ;
            "The test program, its root fixture and the test stubs for the methods the combo names go into a new folder: " + sFolder + sCRLF + sCRLF + ;
            If(Analysis.WS.bIni, ;
                ("The workspace file is changed to name the test program, and its " + Analysis.WS.sWsFile + " to have that folder among its source folders. The old ones are kept beside them, as .bak files."), ;
                "The workspace file is changed to name that folder and the test program. The old one is kept beside it, as a .bak file.") + sCRLF + sCRLF + ;
            sWarning + ;
            "If the workspace is open in the Studio, close it first.") "Set up test program" (If((sWarning = ""), MB_DEFBUTTON1, MB_DEFBUTTON2)) to iAnswer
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

        // the run panel while it works: fetching DFUnit takes a while (2026-12-18: nothing showed at all)
        Send ShowRunStep of oBuilderRunPanel "Set up test program" ;
            (If(bInstall, ("Writing the test program and its stubs, and getting DFUnit" + If(Analysis.WS.bIni, " from GitHub (git)", " (df-cli)") + "..."), "Writing the test program and its stubs...")) sFolder
        Send Cursor_Wait of Cursor_Control
        Get SetUpTestProgram of oBuilder Analysis (TopWanted(oSteps)) bInstall (&asLog) to iResult
        Send Stop_StatusPanel of oBuilderRunPanel
        Send Cursor_Ready of Cursor_Control
        If (iResult <> CI_BuilderSetUpRefused and iResult <> CI_BuilderSetUpHasProgram) Begin
            Send ShowValue of (oOutput_fm(oViewHost(Self))) sFolder
        End
        // The workspace file has changed: the next step analyzes it again
        If (iResult = CI_BuilderSetUpDone or iResult = CI_BuilderSetUpNotInstalled) Begin
            Set psAnalyzed of oSteps to ""
            Set pbHasTestProgram of oSteps to True
            Set piPendingStubs of oSteps to -1
            // the box under '4.' no longer says there is no test program
            Send RefreshAlsoRun
        End
        Send FTInfoBox (StrJoinFromArray(asLog, sCRLF)) "Set up test program"
        // analyzed again at once: without an analysis steps 2 and 3 stayed greyed out, and nothing said why
        // (2026-12-18)
        If (iResult = CI_BuilderSetUpDone or iResult = CI_BuilderSetUpNotInstalled) Begin
            Get AnalyzeWorkspace to bOk
        End
    End_Procedure

    // The command line of Other... asked for, the last one shown: True when one is given, and saved
    // (psFillInCommand). CS_BuilderPromptMark marks where the tool takes its first instruction.
    Function AskOwnCommand Returns Boolean
        String sCommand sBody
        Boolean bYes
        Get psFillInCommand of oSteps to sCommand
        If (Trim(sCommand) = "") Begin
            Move ('mytool "' + CS_BuilderPromptMark + '"') to sCommand
        End
        Move ("<p>The command line that starts the AI coding tool. It runs in a console window, in the workspace folder.</p>" + ;
            "<p>Put <b>" + CS_BuilderPromptMark + "</b> where the tool takes its first instruction, in double quotes - the instruction to read AGENTS.md goes there. " + ;
            "Without it the tool starts without the instruction, and you paste it - it is copied.</p>" + ;
            "<p>The program must be on the PATH, or give its full path in double quotes.</p>") to sBody
        Get FTInputBox "Fill in with another AI tool" sBody "Command line:" (&sCommand) "Use it" "Cancel" to bYes
        If (bYes = False or Trim(sCommand) = "") Begin
            Function_Return False
        End
        Set psFillInCommand of oSteps to (Trim(sCommand))
        Send SaveUserSettingText of oBuilderSettings "FillInCommand" (Trim(sCommand))
        Function_Return True
    End_Function

    // The stubs filled in by an AI coding tool: the one chosen under the box under '3. Fill in stubs' (psFillInTool), started in a
    // console window in the workspace folder with the first prompt (FillPrompt) - it reads AGENTS.md beside the
    // stubs, and the user watches it work and answers there. Without that tool on this computer the prompt goes on
    // the clipboard, for whichever AI coding tool the user has. The stubs are the ones written last
    // (the Files go to folder), else the test program's - a test program set up before AGENTS.md was written gets one
    // now - else the builder's own folder. Its AGENTS.md is written again first, from this analysis.
    Procedure FillInWithAI
        tBuilderResult Analysis
        tBuilderAITask Task
        String[] asFolders asLog
        String sFolder sCommand sTool sCRLF sComSpec sProgram sTestFolder sDone sScript sRecord
        Integer iAnswer iRecorded
        Boolean bOk bStarted bSafe

        Move (Character(13) + Character(10)) to sCRLF
        If (WorkspaceIsAnalyzed(Self) = False) Begin
            Procedure_Return
        End
        Get pResult of oSteps to Analysis
        // The run panel shows at once: writing AGENTS.md reads the last test run's results, and takes a moment
        Send Cursor_Wait of Cursor_Control
        Send ShowRunStep of oBuilderRunPanel ("Fill in with " + AIToolLabel(oSteps)) ("Writing " + CS_BuilderAgentsFile + ", the instructions for the AI...") ""

        // The stubs written last, in this session
        Get psShown of (oOutput_fm(oViewHost(Self))) to sFolder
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
                    Get WriteAgentFiles of oBuilder Analysis (TopWanted(oSteps)) sTestFolder sProgram (&asLog) to bOk
                    Get AgentsFolder of oBuilder asFolders to sFolder
                End
            End
        End
        // Else the builder's own folder - made for Add more tests, which needs no stubs
        If (sFolder = "") Begin
            Get StubFolder of oBuilder Analysis.WS.sHome to sTestFolder
            Move sTestFolder to asFolders[0]
            Get AgentsFolder of oBuilder asFolders to sFolder
            If (sFolder = "" and (IsMoreTestsStep(oSteps) or IsFixBugsStep(oSteps))) Begin
                Move (rfDirectoryCreateEx(sTestFolder, False)) to bOk
                Move sTestFolder to sFolder
            End
        End
        // Written again, from this analysis: the methods still without a test, and the commands of this release
        If (sFolder <> "") Begin
            Get ExistingTestProgram of oBuilder Analysis to sProgram
            Get WriteAgentFiles of oBuilder Analysis (TopWanted(oSteps)) sFolder sProgram (&asLog) to bOk
        End
        Send Stop_StatusPanel of oBuilderRunPanel
        Send Cursor_Ready of Cursor_Control
        If (sFolder = "") Begin
            Send FTInfoBox ("There are no test stubs to fill in yet." + sCRLF + sCRLF + ;
                "Write test stubs, or Set up test program, first: both write the stubs, and " + CS_BuilderAgentsFile + " beside them - the instructions for an AI coding tool.") "Fill in the stubs"
            Procedure_Return
        End

        // What the tool is asked for, on the clipboard too: for another tool than the one started here
        Get AITask of oSteps sFolder Analysis.WS.sHome to Task
        Move (rfSetClipboardText(Task.sPrompt)) to bOk
        Get psFillInTool of oSteps to sTool
        If (sTool = CS_BuilderAIToolOther and Trim(psFillInCommand(oSteps)) = "") Begin
            If (AskOwnCommand(Self) = False) Begin
                Procedure_Return
            End
        End
        Get AIToolCommandLine of oBuilder sTool (psFillInCommand(oSteps)) to sCommand
        // A command line typed under Other... is run as it is: a program that is not there only showed "is not
        // recognized" in the console window, while this window took the tool as started (2026-12-21)
        If (sCommand = "" or (sTool = CS_BuilderAIToolOther and AIOwnCommandFound(oBuilder, sCommand) = False)) Begin
            Send FTInfoBox (AIToolMissingText(oSteps, Task, sTool, sCommand, sFolder, Analysis.WS.sHome)) Task.sTitle
            Procedure_Return
        End
        // Yes is the answer to change to when the code under test changes, or what the tool does cannot be undone
        Move (Task.bFix = False and InGitRepository(oBuilder, Analysis.WS.sHome)) to bSafe
        Get FTYesNoBox (AIStartQuestion(oSteps, Task, sTool, sCommand, sFolder, Analysis.WS.sHome)) Task.sTitle (If(bSafe, MB_DEFBUTTON1, MB_DEFBUTTON2)) to iAnswer
        If (iAnswer <> MBR_Yes) Begin
            Procedure_Return
        End
        // The tool runs the tests too: a test that changes Filelist.cfg must not leave the change behind. A copy of it
        // kept for an AI tool before, never looked at, is looked at first.
        If (IsWorkspace(oAISession, psAnalyzed(oSteps))) Begin
            Send FilelistAfterAI
        End
        Send AskFilelistLeft Analysis.WS.sFilelist
        // the methods this round gets wait: the next analysis records each once more tests call it, and leaves it out
        Move "" to sRecord
        If (Task.bMore) Begin
            Get RecordMoreTestsRound of oBuilder Analysis to iRecorded
            Move (MoreRecordFile(oBuilder, Analysis.WS)) to sRecord
        End
        Get_Environment "ComSpec" to sComSpec
        If (Trim(sComSpec) = "") Begin
            Move "cmd.exe" to sComSpec
        End
        // AGENTS.md tells the tool to write its summary into AIDone.txt when it is done: a file left from an earlier
        // run would read as done at once
        Get AIDoneFile of oBuilder sFolder to sDone
        If (sDone <> "" and vFilePathExists(sDone)) Begin
            Move (rfDeleteFile(sDone)) to bOk
        End
        // Codex said it had written the done file, and had not (2026-12-19): its own notify setting has a script write
        // its last message there at the end of each of its turns (WithCodexNotify)
        If (sTool = CS_BuilderAIToolCodex) Begin
            Get WriteAIDoneScript of oBuilder to sScript
            Move (WithCodexNotify(oBuilder, sCommand, sScript, sDone)) to sCommand
        End
        Set psAIFinished of oSteps to ""
        Send StartSession of oAISession (psAnalyzed(oSteps)) (AIToolSubject(oSteps)) sDone Analysis.WS.sFilelist sRecord
        // The stubs a Fill in the stubs round is given: when the tool is done, those the next analysis finds not filled
        // in it left (LeftStubsOf) - AGENTS.md tells it to skip a stub left before, which has a // Left: line
        If (Task.bFill) Begin
            Send SaveGivenStubs of oAISession (PendingStubNames(oBuilder, Analysis.asFiles))
        End
        // Started with its handle kept, so the window can tell when its window is closed (2026-12-17); if that
        // fails, the way it was started before - then only AIDone.txt says it is done
        Get StartProcess of oAIProcess (Trim(sComSpec)) (AIToolParameters(oBuilder, sCommand, Task.sPrompt)) Analysis.WS.sHome True to bStarted
        If (bStarted = False) Begin
            Send vShellExecute "open" (Trim(sComSpec)) (AIToolParameters(oBuilder, sCommand, Task.sPrompt)) Analysis.WS.sHome
        End
        Set pbWindowWatched of oAISession to bStarted
        Set pbEnabled of oAIWatch_tmr to True
        // Nothing the Next line reads changes until the tests run again: say what is going on, and what comes next
        // (2026-12-13: it went on saying "Click 3. Add more tests" while the round ran, and after)
        Set psAIStarted of oSteps to (AIToolSubject(oSteps) + " was started in its own window, to " + Lowercase(Task.sTitle) + ".")
        Send UpdateSteps
    End_Procedure

    // When an AI tool is done: the workspace's Filelist.cfg put back as it was before the tool started, if a test changed
    // it - the line about it at the top of the report.
    Procedure FilelistAfterAI
        Send ShowAboveReport (FilelistPutBack(oAISession))
    End_Procedure

    // sLine above the report; nothing for "".
    Procedure ShowAboveReport String sLine
        String sCRLF
        If (Trim(sLine) <> "") Begin
            Move (Character(13) + Character(10)) to sCRLF
            Send SetReportText (Trim(sLine) + sCRLF + sCRLF + psReportText(Self))
        End
    End_Procedure

    // The workspace's Filelist.cfg sFilelist was changed since an AI tool started, and the builder was closed before the
    // tool was done, so nobody put it back: the user is asked - days may have passed, and the change may be their own.
    Procedure AskFilelistLeft String sFilelist
        String sQuestion
        Integer iAnswer
        Get FilelistLeftQuestion of oAISession sFilelist to sQuestion
        If (sQuestion = "") Begin
            Procedure_Return
        End
        Get FTYesNoBox sQuestion "Filelist.cfg was changed" MB_DEFBUTTON2 to iAnswer
        Send ShowAboveReport (SettleFilelistLeft(oAISession, sFilelist, (iAnswer = MBR_Yes)))
    End_Procedure

    // Every 2 seconds while an AI tool step 3 started runs (oAIWatch_tmr): when it has written AIDone.txt, its summary
    // goes at the top of the report and the Next line says it has finished; when its window is closed, the Next line
    // says so, and the watching stops. When another workspace shows by then, nothing of it goes into that one's report: a
    // line above the Instructions says it, and the summary waits for the analysis of its own workspace (LeftAIDoneLines).
    Procedure CheckAIDone
        String sTool sReport
        Boolean bRunning bHere bWorked bShow
        Get psTool of oAISession to sTool
        Get IsWorkspace of oAISession (psAnalyzed(oSteps)) to bHere
        If (HasDoneFile(oAISession)) Begin
            If (bHere) Begin
                Get DoneReport of oAISession (psReportText(Self)) to sReport
                Send SetReportText sReport
                Set psAIFinished of oSteps to (sTool + " has finished - what it says it did is at the top of the report.")
                Send ShowAboveReport (EndSession(oAISession, True))
                Send UpdateSteps
            End
            Else If (pbWorking(oAISession)) Begin
                Send EndElsewhere of oAISession True
                Send SetNextText (psNextShown(Self))
            End
            If (pbWindowWatched(oAISession) = False) Begin
                Set pbEnabled of oAIWatch_tmr to False
            End
        End
        If (pbWindowWatched(oAISession)) Begin
            Get IsProcessRunning of oAIProcess to bRunning
            If (bRunning = False) Begin
                Send CleanUp of oAIProcess
                Set pbWindowWatched of oAISession to False
                Set pbEnabled of oAIWatch_tmr to False
                Get pbWorking of oAISession to bWorked
                If (bWorked and bHere) Begin
                    Send ShowAboveReport (EndSession(oAISession, False))
                    If (psAIStarted(oSteps) <> "" and psAIFinished(oSteps) = "") Begin
                        Set psAIFinished of oSteps to (sTool + "'s window was closed, without saying it had finished.")
                    End
                    Send UpdateSteps
                End
                Else If (bWorked) Begin
                    Send EndElsewhere of oAISession False
                    Send SetNextText (psNextShown(Self))
                End
            End
        End
        // The line about the AI tool that still works, pushed again when its minutes change
        Get WorkingLineIsOld of oAISession to bShow
        If (bShow) Begin
            Send SetNextText (psNextShown(Self))
        End
    End_Procedure

    // Whether step sStep (its button's caption, "4. Run tests") may start: True at once when no AI tool that step 3
    // started still works on this workspace (QuestionBefore); otherwise the user is asked (2026-12-26) - many AI tools
    // run while a test set is built, and one still working in its window was easy to miss. When the builder cannot see
    // the tool's window, only the tool saying it has finished would end the question: the answer Yes ends it then.
    Function AIWorkingAllows String sStep Returns Boolean
        String sQuestion
        Integer iAnswer
        Get QuestionBefore of oAISession sStep (psShown(oWorkspace_fm(oWorkspaceHost(Self)))) to sQuestion
        If (sQuestion = "") Begin
            Function_Return True
        End
        Get FTYesNoBox sQuestion (psTool(oAISession) + " is still working") MB_DEFBUTTON2 to iAnswer
        If (iAnswer <> MBR_Yes) Begin
            Function_Return False
        End
        If (pbWindowWatched(oAISession) = False) Begin
            Set pbWorking of oAISession to False
            Send SetNextText (psNextShown(Self))
        End
        Function_Return True
    End_Function

    // The program is closing (oMain asks): True when it may. While an AI tool still works the user is asked first - the
    // tool goes on in its own window, but nobody watches it.
    Function MayClose Returns Boolean
        String sQuestion
        Integer iAnswer
        Get CloseQuestion of oAISession to sQuestion
        If (sQuestion = "") Begin
            Function_Return True
        End
        Get FTYesNoBox sQuestion (psTool(oAISession) + " is still working") MB_DEFBUTTON2 to iAnswer
        Function_Return (iAnswer = MBR_Yes)
    End_Function

    // The AI tool's window, started with its handle kept, so the watch below can tell when it is closed
    Object oAIProcess is a cRDCAsyncProcess
    End_Object

    Object oAIWatch_tmr is a cTimer
        Set piTimeout to 2000
        Procedure OnTimer
            Send CheckAIDone of oTestBuilder
        End_Procedure
    End_Object

    // The test program compiled (df-cli) and its tests run; their results - how many passed, and each failure's
    // message - shown above the report. Then the workspace is analyzed again, so the methods the tests now call
    // leave the list. The work is the engine's (MoveKeptTests, CompileKeptTests, RunTestProgram, RunExtraLines).
    Procedure RunTests
        tBuilderResult Analysis
        tBuilderTestFailure[] aFailures
        tBuilderKeptRun KeptRun
        String[] asLog asResults asExtra
        String sProgram sResults sExe
        Integer iTests iTestsBefore
        Boolean bOk bKept bAnyTests

        If (WorkspaceIsAnalyzed(Self) = False) Begin
            Procedure_Return
        End
        Get pResult of oSteps to Analysis
        // what an AI tool did shows from this run on - also when it ends before the analysis, on a compile error
        Set psAIStarted of oSteps to ""
        Set psAIFinished of oSteps to ""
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
        // A test program that records no coverage: the line that makes it, after a Yes, before it is compiled
        Send OfferCoverageDefine Analysis (&asLog)

        // Kept tests: the stubs filled in since the last run move up to the other tests first
        Move (WorkspaceNumber(Self, CS_BuilderKeepTestsSetting, 0) = 1) to bKept
        If (bKept) Begin
            Send MoveKeptTests of oBuilder Analysis sProgram (&KeptRun) (&asLog)
        End

        // The run panel shows what runs and how long it has run, against the last time (saved per test program)
        Get LastRunTestCount of oBuilder Analysis sProgram to iTestsBefore
        Get TestProgramExe of oBuilder sProgram to sExe
        Set piExpectedBuildSeconds of oBuilder to (UserSettingNumber(oBuilderSettings, ("BuildSeconds " + sProgram), 0))
        Set piExpectedTestSeconds  of oBuilder to (UserSettingNumber(oBuilderSettings, ("TestSeconds " + sProgram), 0))
        Set phoRunPanel of oBuilder to oBuilderRunPanel
        Set pbRunStopped of oBuilder to False
        Send ShowRunStep of oBuilderRunPanel "Run tests" ("Compiling the test program, " + sExe + " (df-cli)...") ""
        // From here until the tests have run, the cross of the run panel stops the run
        Send AllowStop of oBuilderRunPanel True
        Get CompileKeptTests of oBuilder Analysis sProgram (&KeptRun) (&asLog) to bOk
        If (bOk) Begin
            Send SaveUserSettingNumber of oBuilderSettings ("BuildSeconds " + sProgram) (piBuildSeconds(oBuilder))
            Send ShowRunStep of oBuilderRunPanel "Run tests" ("Running the tests of " + sExe + "...") ;
                (If((iTestsBefore > 0), (String(iTestsBefore) + " tests at the last run"), ""))
            Get RunTestProgram of oBuilder Analysis sProgram (&asLog) to sResults
        End
        If (sResults <> "") Begin
            Send SaveUserSettingNumber of oBuilderSettings ("TestSeconds " + sProgram) (piTestSeconds(oBuilder))
            // Each failure with its file and line, and marked when it is a known bug
            Get LastRunFailures of oBuilder Analysis sProgram (&iTests) to aFailures
            Get ResultLines of oBuilder iTests aFailures Analysis.WS.sHome to asResults
            Move (SizeOfArray(asResults) > 0) to bAnyTests
            If (bAnyTests = False) Begin
                Move "The test program ran, but has no tests yet." to asLog[SizeOfArray(asLog)]
            End
            // These lines go with the counts, above the known bugs - their list ends the results (LinesBeforeKnownBugs)
            Get RunExtraLines of oBuilder Analysis sProgram sResults bAnyTests aFailures (pasOnRequestGroups(oSteps)) bKept KeptRun.sRoot (paLeftStubs(oSteps)) to asExtra
            Get LinesBeforeKnownBugs of oBuilder asResults asExtra to asResults
        End
        Set phoRunPanel of oBuilder to 0
        Send AllowStop of oBuilderRunPanel False
        Send Cursor_Ready of Cursor_Control

        Send TakeTestRun of oSteps (sResults <> "") (SizeOfArray(asResults) > 0) aFailures
        Move (AppendArray(asResults, asLog)) to asResults
        Move (InsertInArray(asResults, 0, ("---- Run tests, " + String(CurrentDateTime()) + " - " + sProgram))) to asResults
        Set pasTestResults to asResults
        // Stopped by the user: the panel closes at once. The workspace is analyzed again only when test files changed.
        If (pbRunStopped(oBuilder) and KeptRun.iPromoted = 0 and KeptRun.iAdded = 0 and KeptRun.iTried = 0) Begin
            Send UpdateSteps
            Send ShowReport
            Send Stop_StatusPanel of oBuilderRunPanel
            Procedure_Return
        End
        // For the record of test runs: the analysis adds how many methods have a test now, and saves it
        Set pRunDay of oSteps to (RunDayOf(oBuilder, iTests, aFailures, CurrentDateTime()))
        // The panel stays up: AnalyzeWorkspace shows it for the analysis, and closes it once the results show
        Get AnalyzeWorkspace to bOk
    End_Procedure

    // The workspace opened in the DataFlex Studio this program runs on - to run the tests in its debugger. A workspace
    // of an earlier release opens in its own release's Studio (StudioFileFor): this one would rewrite its .sws as JSON.
    Procedure OpenInStudio
        tBuilderWorkspace WS
        String[] asMissing
        String sSws sStudio sCRLF
        Integer iAnswer

        Get psShown of (oWorkspace_fm(oWorkspaceHost(Self))) to sSws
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
        Get ReadWorkspace of oBuilder sSws to WS
        Get StudioFileFor of oBuilder WS to sStudio
        If (sStudio = "" and WS.bIni) Begin
            Send FTInfoBox ("The DataFlex " + WS.sDfVersion + " Studio was not found on this computer. The workspace is of that release: the DataFlex 26 Studio would change its workspace file to its own form, which DataFlex " + WS.sDfVersion + " cannot read.") "Open in Studio"
            Procedure_Return
        End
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

    // The workspace file with the test program (psTestWorkspace) opened in place of this one, after a Yes, and analyzed.
    // False: step 2 goes on with this file, to '2. Set up test program', which asks first.
    Function OpenTestWorkspace Returns Boolean
        String sTests sCRLF sThis
        Integer iAnswer
        Boolean bOk
        Move (Character(13) + Character(10)) to sCRLF
        Get psTestWorkspace of oSteps to sTests
        Move (FileNameOf(oSteps, psAnalyzed(oSteps))) to sThis
        Get FTYesNoBox (sThis + " has no test program, but another workspace file in the same folder has one: " + FileNameOf(oSteps, sTests) + "." + sCRLF + sCRLF + ;
            "Open " + FileNameOf(oSteps, sTests) + " in the builder now?" + sCRLF + sCRLF + ;
            "Yes: the builder opens that file and analyzes it." + sCRLF + sCRLF + ;
            If(pbCanSetUp(oSteps), ("No: the builder asks whether to set up a test program for " + sThis + " too."), "No: nothing is changed.")) "Open test workspace" MB_DEFBUTTON1 to iAnswer
        If (iAnswer <> MBR_Yes) Begin
            Function_Return (pbCanSetUp(oSteps) = False)
        End
        Send ShowWorkspace sTests
        Get AnalyzeWorkspace to bOk
        Function_Return True
    End_Function

    // Step 2: a workspace without a test program gets one (Set up test program); one that has it gets stubs for its
    // next riskiest methods (Write test stubs). One whose tests are in another workspace file of the same folder:
    // that file is opened (OpenTestWorkspace). Which one, the analysis tells - made first when there is none.
    Procedure Step2
        If (WorkspaceIsAnalyzed(Self) = False) Begin
            Procedure_Return
        End
        If (pbHasTestProgram(oSteps) = False and psTestWorkspace(oSteps) <> "") Begin
            If (OpenTestWorkspace(Self)) Begin
                Send UpdateSteps
                Procedure_Return
            End
        End
        If (pbHasTestProgram(oSteps) or pbCanSetUp(oSteps) = False) Begin
            Send WriteTestStubs
        End
        Else Begin
            Send SetUpTestProgram
        End
        Send UpdateSteps
    End_Procedure

    // The methods '2. Write test stubs' gives no stub, as WriteStubs decides it (NoStubNames): read once, after an
    // analysis and after a write (pasNoStub). Not known (pbNoStubKnown False) before an analysis, without a test
    // program (step 2 sets one up), and while 'New stubs go:' is still to be asked: the click asks it first.
    Procedure RefreshNoStubNames
        tBuilderResult Analysis
        String[] asNone
        String sProgram sRoot
        Integer iSaved
        Set pbNoStubKnown of oSteps to False
        Set pasNoStub of oSteps to asNone
        Get pResult of oSteps to Analysis
        If (psAnalyzed(oSteps) = "" or Analysis.WS.sError <> "" or pbHasTestProgram(oSteps) = False) Begin
            Procedure_Return
        End
        Get ExistingTestProgram of oBuilder Analysis to sProgram
        Get RootFixtureFile of oBuilder Analysis sProgram to sRoot
        Move 2 to iSaved
        If (sRoot <> "") Begin
            Get WorkspaceNumber CS_BuilderKeepTestsSetting 0 to iSaved
        End
        If (iSaved = 0) Begin
            Procedure_Return
        End
        If (iSaved = 1) Begin
            Set psKeptTestsFolder of oBuilder to (KeptTestsFolder(oBuilder, Analysis.WS.sHome))
        End
        Set pasNoStub of oSteps to (NoStubNames(oBuilder, Analysis, StubFolder(oBuilder, Analysis.WS.sHome)))
        Set psKeptTestsFolder of oBuilder to ""
        Set pbNoStubKnown of oSteps to True
    End_Procedure

    // How many stubs '2. Write test stubs' would write now, for the choice under it (piNewStubs; -1 = not known).
    Procedure RefreshNewStubs
        Set piNewStubs of oSteps to (NewStubsFor(oSteps, TopWanted(oSteps)))
    End_Procedure

    // The options under the steps' buttons always show, enabled only while a choice there changes what its step
    // does (their IsEnabled: TopChoiceMatters, Step3HasWork, AlsoRunMatters), so the window does not change shape at
    // the first analysis (2026-12-17). What shows only after one: 'New stubs go:' - for a workspace that has tests -
    // the output folder and its Open button.
    Procedure UpdateOptions
        tBuilderResult Analysis
        Boolean bAnalyzed
        Get pResult of oSteps to Analysis
        Move (psAnalyzed(oSteps) <> "" and Analysis.WS.sError = "") to bAnalyzed
        Send ShowRender of (oKeepTests_cf(oViewHost(Self))) (bAnalyzed and pbHasTestProgram(oSteps))
        Send ShowRender of (oOutput_fm(oViewHost(Self))) bAnalyzed
        Send UpdateRender of (oOpen_btn(oViewHost(Self))) bAnalyzed
    End_Procedure

    // Step 2's and step 3's captions, the options and the Next line, from what is known now.
    Procedure UpdateSteps
        String sNext
        Send UpdateCaption of (oStep2_btn(oViewHost(Self))) (Step2Caption(oSteps))
        Send UpdateCaption of (oFillIn_btn(oViewHost(Self))) (Step3Caption(oSteps))
        Send UpdateOptions
        // the Instructions caption above it says what it is: the text starts with a capital
        Move (NextStep(oSteps)) to sNext
        Send SetNextText (" " + Uppercase(Left(sNext, 1)) + Right(sNext, (Length(sNext) - 1)))
        Send UpdateNextStepButton sNext
    End_Procedure

    // The step the Next line names - "click 4. Run tests" - wears the main action's amber (UpdatePrimary); the others
    // do not. "click 'Stubs left" names 'Stubs left...' (5). The first one named wins; none named, none amber.
    Procedure UpdateNextStepButton String sNext
        Handle hoHost
        Integer iBest
        Get ButtonNamed of oSteps sNext to iBest
        Move (oViewHost(Self)) to hoHost
        Send UpdatePrimary of (oAnalyze_btn(hoHost))  (iBest = 1)
        Send UpdatePrimary of (oStep2_btn(hoHost))    (iBest = 2)
        Send UpdatePrimary of (oFillIn_btn(hoHost))   (iBest = 3)
        Send UpdatePrimary of (oRunTests_btn(hoHost)) (iBest = 4)
        Send UpdatePrimary of (oLeftStubs_btn(hoHost)) (iBest = 5)
    End_Procedure

    // The buttons' enabled states, from what is known now - what each cRDCButton's IsEnabled said, asked when idle
    // until 2026-12-19 (oButtonsIdle). UpdateEnabled pushes only a change, so asking on every idle tick costs nothing.
    // The choices under the steps too, as their pbAutoEnable and IsEnabled did: each enabled while its choice changes
    // what its step does.
    Procedure RefreshButtons
        tBuilderResult Analysis
        Handle hoHost
        Get pResult of oSteps to Analysis
        Move (oViewHost(Self)) to hoHost
        Send UpdateEnabled of (oStep2_btn(hoHost))     (Step2HasWork(oSteps))
        Send UpdateEnabled of (oFillIn_btn(hoHost))    (Step3HasWork(oSteps))
        Send UpdateEnabled of (oRunTests_btn(hoHost))  (pbHasTestProgram(oSteps))
        Send UpdateEnabled of (oMethods_btn(hoHost))   (psAnalyzed(oSteps) <> "" and Analysis.WS.sError = "")
        Send UpdateEnabled of (oFoundBugs_btn(hoHost)) (SizeOfArray(paFoundBugs(oSteps)) > 0)
        Send UpdateEnabled of (oLeftStubs_btn(hoHost)) (SizeOfArray(paLeftStubs(oSteps)) > 0)
        Send ShowEnabled   of (oTop_cf(hoHost))        (TopChoiceMatters(oSteps))
        Send ShowEnabled   of (oFillInTool_cf(hoHost)) (Step3HasWork(oSteps))
        Send ShowEnabled   of (oAlsoRun_cf(hoHost))    (AlsoRunMatters(oSteps))
        // The Connections file row always shows: its buttons are enabled when they can do something - Choose once a
        // workspace is analysed, Copy when it has a DFConnId.ini of its own, Test connection once a file is chosen.
        Move (oDatabaseHost(Self)) to hoHost
        Send UpdateEnabled of (oChooseDb_btn(hoHost)) (psAnalyzed(oSteps) <> "" and Analysis.WS.sError = "")
        Send UpdateEnabled of (oCopyDb_btn(hoHost))   (psAnalyzed(oSteps) <> "" and Analysis.WS.sError = "" and vFilePathExists(AppConnectionsFile(oBuilder, Analysis.WS)) <> 0)
        Send UpdateEnabled of (oTestDb_btn(hoHost))   (psAnalyzed(oSteps) <> "" and Analysis.WS.sError = "" and psConnectionsFile(oBuilder) <> "")
    End_Procedure

    // The report box's text: plain text, shown as it is - in a fixed-width font, its lines and spaces kept, to select
    // and copy - and a line longer than the box wrapped, as the report's edit wrapped it (pre-wrap; overflow-wrap
    // breaks a long path too). Unwrapped, the longest line set the box's width: wider than the window, with a scroll
    // bar (2026-12-19). On the ground the report's edit had (the view grey in the dark theme, white in the light one). Shown at
    // once (PushHtml): a long step often follows.
    // The selection shows, a right-click opens Copy and Select all, and Ctrl+A selects the report alone: the box's
    // pbCopyMenu (RDCFlexTron 0.9.42) - the theme hides a selection everywhere but in an input (2026-12-21).
    Procedure SetReportText String sText
        String sStyle
        Set psReportText to sText
        Move ("margin:0; padding:6px 8px; min-height:100%; box-sizing:border-box; font-family:Consolas,monospace; font-size:14px; white-space:pre-wrap; overflow-wrap:anywhere; user-select:text; cursor:text; color:#" + FTColorHex(FTThemeInk()) + ;
            "; background:#" + FTColorHex(If(BuilderIsDark(), FTViewBg(), clWhite))) to sStyle
        Send PushHtml of (oReport_htm(oViewHost(Self))) ('<pre style="' + sStyle + '">' + FTHtmlEscape(sText) + '</pre>')
    End_Procedure

    // The Next line's text, in its band: bold, a pixel under the FlexTron controls' 12 px (ftcontrols.css), as bold
    // reads larger - an HTML box's own text is larger still, and so were 10 pt and 1.15 em (2026-12-19) - on BuilderBandColor - set apart by lightness and weight, not by colour alone. A long text wraps.
    Procedure SetNextText String sText
        String sStyle sWorking sInk sLine
        Set psNextShown to sText
        Get FTColorHex (FTThemeInk()) to sInk
        Move ("padding:6px 8px; font-weight:bold; font-size:11px; user-select:text; color:#" + sInk + ;
            "; background:#" + FTColorHex(BuilderBandColor())) to sStyle
        // An AI tool step 3 started still works, or has ended while another workspace shows: a line of its own above,
        // framed - set apart by the frame, not by colour
        Get LineAbove of oAISession (psAnalyzed(oSteps)) to sLine
        Move "" to sWorking
        If (sLine <> "") Begin
            Move ('<div style="padding:5px 8px; margin-bottom:4px; font-weight:bold; font-size:11px; user-select:text; color:#' + sInk + ;
                '; border:2px solid #' + sInk + ';">' + FTHtmlEscape(sLine) + '</div>') to sWorking
        End
        // Pushed at once (PushHtml), not queued (UpdateHtml): a change made outside a click - the AI watch's timer saying
        // the tool has finished (CheckAIDone) - waited for an idle tick that did not send it, and the line went on
        // saying the tool was still running (2026-12-19).
        Send PushHtml of (oNext_htm(oViewHost(Self))) (sWorking + '<div style="' + sStyle + '">' + FTHtmlEscape(Trim(sText)) + '</div>')
    End_Procedure

    // Other... chosen under step 3: its command line asked for, after the web event the choice came in (a modal panel
    // cannot open inside it - the click relay sends this). No command line, and the choice goes back.
    Procedure FillInOtherChosen
        Handle hoCombo
        Move (oFillInTool_cf(oViewHost(Self))) to hoCombo
        If (AskOwnCommand(Self) = False) Begin
            Set pbFillingFillIn to True
            Send ShowValue of hoCombo (psFillInTool(oSteps))
            Set pbFillingFillIn to False
            Procedure_Return
        End
        Set psFillInTool of oSteps to CS_BuilderAIToolOther
        Send SaveUserSettingText of oBuilderSettings "FillInTool" CS_BuilderAIToolOther
        Send UpdateSteps
    End_Procedure

    // Step 1: the 1. Analyze button
    Procedure Step1
        Boolean bOk
        Get AnalyzeWorkspace to bOk
    End_Procedure

    // The choices under button 2 made again from the last analysis: only the numbers below the methods worth a
    // test it found, then "All N methods worth a test" - a workspace with 17 gets that one choice, as 20 or 100
    // would give the same 17. The workspace's saved choice (CS_BuilderTopSetting: the number, -1 = All) is shown
    // again; without one, the choice made stays when it is still there. A number no longer offered is All.
    Procedure RefreshTopChoices
        String sOld sChoice
        Integer iItem iCount iSaved iOld iPick

        Get psShown of (oTop_cf(oViewHost(Self))) to sOld
        Get TopChoiceNumber of oSteps sOld to iOld
        Get WorkspaceNumber CS_BuilderTopSetting 0 to iSaved
        If (iSaved > 0) Begin
            Move iSaved to iOld
        End
        Set pbFillingTop to True
        Send Combo_Delete_Data of (oTop_cf(oViewHost(Self)))
        Send Combo_Fill_List of (oTop_cf(oViewHost(Self)))
        Get Combo_Item_Count of (oTop_cf(oViewHost(Self))) to iCount
        Move (Combo_Value((oTop_cf(oViewHost(Self))), (iCount - 1))) to sChoice
        // Greyed out when even the last choice, All, writes no new stub: a list of choices that each say "- no new
        // stubs" looked like choices that do nothing (2026-12-13). Set up test program always writes stubs.
        Set pbTopWritesNone of oSteps to (pbHasTestProgram(oSteps) and pbNoStubKnown(oSteps) and iCount > 0 and NewStubsFor(oSteps, TopWantedOf(oSteps, sChoice)) = 0)
        // No choice saved: the smallest that writes a stub - not 20 riskiest that all have one
        If (iSaved = 0 and pbNoStubKnown(oSteps) and pbPickTop(Self)) Begin
            Move -1 to iPick
            For iItem from 0 to (iCount - 1)
                If (iPick = -1 and NewStubsFor(oSteps, TopWantedOf(oSteps, Combo_Value((oTop_cf(oViewHost(Self))), iItem))) > 0) Begin
                    Move iItem to iPick
                End
            Loop
            // none writes a stub: the first
            If (iPick = -1) Begin
                Move 0 to iPick
            End
            Send ShowValue of (oTop_cf(oViewHost(Self))) (Combo_Value((oTop_cf(oViewHost(Self))), iPick))
            Set pbFillingTop to False
            Procedure_Return
        End
        If (iSaved <> -1) Begin
            For iItem from 0 to (iCount - 2)
                If (TopChoiceNumber(oSteps, Combo_Value((oTop_cf(oViewHost(Self))), iItem)) = iOld) Begin
                    Move (Combo_Value((oTop_cf(oViewHost(Self))), iItem)) to sChoice
                End
            Loop
        End
        Send ShowValue of (oTop_cf(oViewHost(Self))) sChoice
        Set pbFillingTop to False
    End_Procedure

    // ---- The controls ---------------------------------------------------------------------------------------------

    /* FLEXTRON CONTROLS (since 2026-12-19): every control of the window is a web control, on two grid hosts of 8 px
       columns (cFTGridHost) that fill the view - the workspace row's and the rest's - as DFRefactorFT's views are built. The buttons' work runs in
       OnButtonClick, after the web click has returned (the library's click relay), where a panel or a file dialog can
       open; their captions change with UpdateCaption (UpdateSteps), their enabled states with UpdateEnabled
       (RefreshButtons, oButtonsIdle) and the next step's amber with UpdatePrimary (UpdateNextStepButton). The fields and
       combos keep the value they show (cBuilderWebControls.pkg: psShown, ShowValue, OnValueChanged); the Next line and
       the report are HTML boxes (SetNextText, SetReportText).

       THE COLUMNS (oViewHost): the steps start at column 13, under the Workspace field - Analyze 12, the others the
       widths of their longest captions, each combo under its step - column 94 takes the extra width, and the right-hand
       buttons the last 16 (Show methods, Found bugs, Show in Explorer). A field or a box that grows spans column 94.
       THE ROWS: 0 Instructions:, 1 the Next line, 2 the steps, 3 their choices, 4 air, 5 Output Info:, 6 the report -
       which takes the extra height - 7 air, 8 Files go to:, 9 air and 10 New stubs go:. The workspace row is a host
       of its own above (oWorkspaceHost). */
    // The workspace row, a host of its own: its buttons sit at the right edge, above the right-hand buttons below,
    // which are narrower - in one grid they would push the steps out of their places. Its field starts where the steps
    // do (piLabelOffset 104: 13 columns), and column 60 takes the extra width.
    Object oWorkspaceHost is a cFTGridHost
        Set Location to 0 0
        Set Size to 26 628
        Set peAnchors to anTopLeftRight
        Set piColumnCount to 88         // the field's 60, column 60, Browse's 11 and Open in Studio's 16
        Set psColumnWidths to "60/minmax(0,1fr)"

        Object oWorkspace_fm is a cBuilderWebCombo
            Set piColumnIndex to 0
            Set piColumnSpan to 61
            Set piRowIndex to 0
            Set psLabel to "Workspace:"
            Set piLabelOffset to 104
            Set psToolTip to "The .sws file of the workspace to analyze. The list has the workspaces analyzed last; Browse... finds another one."

            // Another workspace: the last one's analysis no longer applies - the window goes back to how it starts
            Procedure OnValueChanged
                String sValue
                Get psShown to sValue
                If (psAnalyzed(oSteps) <> "" and Lowercase(Trim(sValue)) <> Lowercase(psAnalyzed(oSteps))) Begin
                    Send ResetForWorkspace of oTestBuilder
                End
            End_Procedure
        End_Object

        Object oBrowse_btn is a cFTWebButton
            Set piColumnIndex to 61
            Set piColumnSpan to 11
            Set piRowIndex to 0
            Set psCaption to "Browse..."
            Set psCSSClass to "ftbtn ftg-folderopen"
            Set psToolTip to "Choose the workspace's .sws file"

            Procedure OnButtonClick
                String sFile sFolder
                Get psShown of oWorkspace_fm to sFile
                Move (Trim(sFile)) to sFile
                Move "" to sFolder
                If (sFile <> "") Begin
                    Move (Left(sFile, RightPos("\", sFile))) to sFolder
                End
                Move (vSelect_File("Workspace files (*.sws)|*.sws", "Choose a workspace", sFolder)) to sFile
                If (sFile <> "") Begin
                    Send ShowWorkspace of oTestBuilder sFile
                End
            End_Procedure
        End_Object

        Object oStudio_btn is a cFTWebButton
            Set piColumnIndex to 72
            Set piColumnSpan to 16
            Set piRowIndex to 0
            Set psCaption to "Open in Studio"
            Set psCSSClass to "ftbtn ftg-externallink"
            Set psToolTip to "Open the workspace in the DataFlex Studio, to run the tests in its debugger"

            Procedure OnButtonClick
                Send OpenInStudio of oTestBuilder
            End_Procedure
        End_Object
    End_Object

    Object oViewHost is a cFTGridHost
        Set Location to 26 0
        Set Size to 241 628
        Set peAnchors to anAll
        Set piColumnCount to 111
        // minmax(0,1fr), not 1fr: a 1fr column is never narrower than its content, and the report's long lines made
        // the whole grid wider than the window, with a scroll bar (2026-12-19)
        Set psColumnWidths to "94/minmax(0,1fr)"
        // The report takes the extra height - minmax(0,1fr), not 1fr, for the same reason: a long report made its row
        // as tall as all its lines, and pushed the rows under it out of the window (2026-12-19). Air above Output Info:,
        // under the report and between the two last rows.
        Set psRowHeights to "4/8px 6/minmax(0,1fr) 7/8px 9/4px"

        Object oInstructions_lbl is a cFTWebLabel
            Set piColumnIndex to 0
            Set piColumnSpan to 40
            Set piRowIndex to 0
            Set psCaption to "Instructions:"
        End_Object

        // What to do now (NextStep), kept current by UpdateSteps (SetNextText). It stands apart: a band of its own
        // (BuilderBandColor) and bold - by lightness and weight, so not by colour alone.
        Object oNext_htm is a cFTWebHtmlBox
            Set piColumnIndex to 0
            Set piColumnSpan to 111
            Set piRowIndex to 1
            Set pbScroll to False
            Set pbServerOnClick to False
        End_Object

        Object oAnalyze_btn is a cFTWebButton
            Set piColumnIndex to 13
            Set piColumnSpan to 12
            Set piRowIndex to 2
            Set psCaption to "1. Analyze"
            Set psToolTip to "Read the workspace and show which methods to unit test first - nothing is written"
            Set pbPrimary to True

            Procedure OnButtonClick
                If (AIWorkingAllows(oTestBuilder, psCaption(Self))) Begin
                    Send Step1 of oTestBuilder
                End
            End_Procedure
        End_Object

        // Step 2: Set up test program, or - once the workspace has one - Write test stubs (Step2, UpdateSteps).
        // Disabled when it has nothing new to write: the Next line says what to choose instead (Step2Advice).
        Object oStep2_btn is a cFTWebButton
            Set piColumnIndex to 25
            Set piColumnSpan to 25
            Set piRowIndex to 2
            Set psCaption to "2. Write test stubs"
            Set psToolTip to "A workspace without unit tests: write a DFUnit test program, with a stub for each of the riskiest methods, and name it in the workspace file. When another workspace file in the same folder has the test program: open that file. A workspace with a test program: write stubs for its next riskiest methods into DFUnitTests\Stubs"

            Procedure OnButtonClick
                If (AIWorkingAllows(oTestBuilder, psCaption(Self))) Begin
                    Send Step2 of oTestBuilder
                End
            End_Procedure
        End_Object

        // Disabled when there is nothing for the AI tool to do: no stub to fill in, no test failing, no test to add
        Object oFillIn_btn is a cFTWebButton
            Set piColumnIndex to 50
            Set piColumnSpan to 26
            Set piRowIndex to 2
            Set psCaption to "3. Fill in stubs..."
            Set psToolTip to "Starts the AI coding tool chosen in the 'Tool used to Fill in stubs' box. It opens in a window of its own, in the workspace folder, and is told to read AGENTS.md. What it is asked to do depends on the last test run, and the button's text shows which: 'Fill in stubs' - write real values and expected results where the stubs say TODO; 'Fix compile errors'; 'Check failing tests'; 'Fix found bugs' - this changes the code under test, so it starts only after you answer Yes; 'Add more tests' - once every test passes, add new tests to unit tests that have few tests for code with many branches. The instruction is also put on the clipboard, so you can paste it into any other AI tool."

            Procedure OnButtonClick
                If (AIWorkingAllows(oTestBuilder, psCaption(Self))) Begin
                    Send FillInWithAI of oTestBuilder
                End
            End_Procedure
        End_Object

        // Enabled once the workspace has a test program (pbHasTestProgram: AnalyzeWorkspace, SetUpTestProgram)
        Object oRunTests_btn is a cFTWebButton
            Set piColumnIndex to 76
            Set piColumnSpan to 18
            Set piRowIndex to 2
            Set psCaption to "4. Run tests"
            Set psToolTip to "Compile the test program and run its tests: the results show above the report, and the methods the tests now call leave the list. Enabled once the workspace has a test program - '2. Set up test program' writes one"

            Procedure OnButtonClick
                If (AIWorkingAllows(oTestBuilder, psCaption(Self))) Begin
                    Send RunTests of oTestBuilder
                End
            End_Procedure
        End_Object

        Object oMethods_btn is a cFTWebButton
            Set piColumnIndex to 95
            Set piColumnSpan to 16
            Set piRowIndex to 2
            Set psCaption to "Show methods..."
            Set psToolTip to "Show the methods of the last analysis, one list at a time: those that most need a test, those that need more tests, and those hard to test. Only for looking - nothing is written"

            Procedure OnButtonClick
                Send ShowBuilderMethods (oBuilder(oTestBuilder)) (pResult(oSteps)) (TopWanted(oSteps))
            End_Procedure
        End_Object

        // Under its step's button: the combos' left edges line up with the buttons' (oViewHost), whose columns are 8 px
        Object oTop_cf is a cBuilderWebCombo
            Set piColumnIndex to 25
            Set piColumnSpan to 25
            Set piRowIndex to 3
            Set peLabelPosition to lpTop
            Set peLabelAlign to alignLeft
            Set psToolTip to "How many new test stubs '2. Write test stubs' writes each time you click it. A test stub is an empty unit test for one method, for the AI tool or you to fill in. The stubs are for the riskiest methods that have neither a test nor a stub yet: a method that has a test or a stub already is passed over, so each click writes this many new stubs, as long as there are that many methods left. All writes a stub for every method left, and says how many that is. Views, dialogs and programs never get stubs, as DFUnit cannot test them well. The box is greyed out before the first analysis, and when no method is left to write a stub for - button 3 then adds more tests instead. It does not change which tests '4. Run tests' runs. The choice is saved for each workspace."
            Set psLabel to "New test stubs each time:"

            // The choices for what is known now (cBuilderSteps' TopChoices)
            Procedure Combo_Fill_List
                String[] asChoices
                Integer iItem
                Get TopChoices of oSteps to asChoices
                For iItem from 0 to (SizeOfArray(asChoices) - 1)
                    Send Combo_Add_Item asChoices[iItem]
                Loop
            End_Procedure

            Procedure End_Construct_Object
                Forward Send End_Construct_Object
                Send Combo_Fill_List
                Send ShowValue (Combo_Value(Self, 0))
            End_Procedure

            // The report follows the choice, once there is one, and the choice is saved for the analysed workspace
            // (CS_BuilderTopSetting): the number, -1 for All
            Procedure OnValueChanged
                String sValue
                If (psAnalyzed(oSteps) = "" or pbFillingTop(oTestBuilder)) Begin
                    Procedure_Return
                End
                Get psShown to sValue
                If (Trim(sValue) <> "") Begin
                    Send SaveWorkspaceNumber of oTestBuilder CS_BuilderTopSetting (If((Left(Trim(sValue), 3) = "All"), -1, TopChoiceNumber(oSteps, sValue)))
                End
                Send ShowReport
                Send RefreshNewStubs of oTestBuilder
                Send UpdateSteps of oTestBuilder
            End_Procedure

        End_Object

        // The AI coding tool '3. Fill in' starts: a command-line one (AIToolNames), or Other... - its command line typed
        // (AskOwnCommand). Saved for every workspace.
        Object oFillInTool_cf is a cBuilderWebCombo
            Set piColumnIndex to 50
            Set piColumnSpan to 26
            Set piRowIndex to 3
            Set peLabelPosition to lpTop
            Set peLabelAlign to alignLeft
            Set psToolTip to "The AI coding tool that button 3 starts in a console window, told to read AGENTS.md: Claude Code, OpenAI's Codex CLI, Google's Antigravity CLI or GitHub's Copilot CLI. The tool must be installed on this computer. To use another tool, choose Other... and type the command line that starts it. The box is greyed out while button 3 is. The choice is saved for all workspaces."
            Set psLabel to "Tool used to Fill in stubs:"

            Procedure Combo_Fill_List
                String[] asNames
                Integer iItem
                Get AIToolNames of oBuilder to asNames
                For iItem from 0 to (SizeOfArray(asNames) - 1)
                    Send Combo_Add_Item asNames[iItem]
                Loop
            End_Procedure

            // The saved tool, if it is still one of them; and the saved command line of Other...
            Procedure End_Construct_Object
                String sSaved
                Forward Send End_Construct_Object
                Send Combo_Fill_List
                Get UserSettingText of oBuilderSettings "FillInTool" CS_BuilderAIToolClaude to sSaved
                If (SearchArray(sSaved, AIToolNames(oBuilder)) = -1) Begin
                    Move CS_BuilderAIToolClaude to sSaved
                End
                Set psFillInTool of oSteps to sSaved
                Set psFillInCommand of oSteps to (UserSettingText(oBuilderSettings, "FillInCommand", ""))
                Set pbFillingFillIn of oTestBuilder to True
                Send ShowValue sSaved
                Set pbFillingFillIn of oTestBuilder to False
            End_Procedure

            // A choice is saved at once, and step 3 names it. Other... asks for its command line - no command line, and
            // the choice goes back.
            Procedure OnValueChanged
                String sValue
                If (pbFillingFillIn(oTestBuilder)) Begin
                    Procedure_Return
                End
                Get psShown to sValue
                // its command line is asked for after the web event (FillInOtherChosen)
                If (sValue = CS_BuilderAIToolOther) Begin
                    Send RelaySend of (FTClickRelay()) oTestBuilder (RefProc(FillInOtherChosen))
                    Procedure_Return
                End
                Set psFillInTool of oSteps to sValue
                Send SaveUserSettingText of oBuilderSettings "FillInTool" sValue
                Send UpdateSteps of oTestBuilder
            End_Procedure

        End_Object

        // Which test groups that run only when asked for (DFUnit 0.1.5 pbTestGroupOnRequest - DFRefactor's database
        // tests) '4. Run tests' runs too. Saved per workspace.
        Object oAlsoRun_cf is a cBuilderWebCombo
            Set piColumnIndex to 76
            Set piColumnSpan to 18
            Set piRowIndex to 3
            Set peLabelPosition to lpTop
            Set peLabelAlign to alignLeft
            Set psToolTip to "Some tests are left out of a normal test run, because they take long or need something special - DFRefactor's database tests, for example. Such tests are in a test group of their own: a fixture class that sets pbTestGroupOnRequest to True puts its tests in one. Choose a group here, and '4. Run tests' runs the tests of that group as well as all the others. The box is greyed out when the workspace has no such test group, or no test program yet, and the text in the box then says which. Test groups need DFUnit 0.1.5 or later. The choice is saved for each workspace."
            Set psLabel to "Tests to run:"

            // The usual tests, and the workspace's groups - or, with nothing to choose, why the box is greyed out
            // (cBuilderSteps' AlsoRunChoices; 2026-12-17: "Usual tests only", greyed out, left the user guessing)
            Procedure Combo_Fill_List
                String[] asChoices
                Integer iItem
                Get AlsoRunChoices of oSteps to asChoices
                For iItem from 0 to (SizeOfArray(asChoices) - 1)
                    Send Combo_Add_Item asChoices[iItem]
                Loop
            End_Procedure

            Procedure End_Construct_Object
                Forward Send End_Construct_Object
                Send Combo_Fill_List
                // not saved: no workspace is analysed yet (OnValueChanged)
                Set pbFillingAlsoRun of oTestBuilder to True
                Send ShowValue CS_BuilderAlsoRunNothing
                Set pbFillingAlsoRun of oTestBuilder to False
            End_Procedure

            // A choice is saved for the analysed workspace at once, and the builder runs those groups from now on
            Procedure OnValueChanged
                String sValue
                If (pbFillingAlsoRun(oTestBuilder)) Begin
                    Procedure_Return
                End
                Get psShown to sValue
                Set pasAlsoRunGroups of oBuilder to (AlsoRunGroups(oSteps, sValue))
                Send SaveWorkspaceText of oTestBuilder CS_BuilderAlsoRunSetting sValue
            End_Procedure

        End_Object

        Object oFoundBugs_btn is a cFTWebButton
            Set piColumnIndex to 95
            Set piColumnSpan to 16
            Set piRowIndex to 3
            Set psCaption to "Found bugs..."
            Set psCSSClass to "ftbtn ftg-bug"
            Set psToolTip to "Show the tests of the last run that found a bug in the code under test: each one's file and line, the bug, how it fails, and its test's code - with a button that shows its file in Windows Explorer. Only for looking - nothing is written"

            Procedure OnButtonClick
                tBuilderResult Analysis
                Get pResult of oSteps to Analysis
                Send ShowFoundBugs (oBuilder(oTestBuilder)) (paFoundBugs(oSteps)) Analysis.WS.sHome
            End_Procedure
        End_Object

        // The stubs the AI tool was given and left (paLeftStubs) - beside Output Info:, under Found bugs...
        Object oLeftStubs_btn is a cFTWebButton
            Set piColumnIndex to 95
            Set piColumnSpan to 16
            Set piRowIndex to 5
            Set psCaption to "Stubs left..."
            Set psCSSClass to "ftbtn ftg-listcheck"
            Set psToolTip to "Show the stubs the AI tool was given to fill in, and left, each with the reason it gave - such a stub needs a change in the code under test, or no test at all. For each one, decide: list its method in NotUnitTested.txt as one no unit test can run, and delete the stub - or, once you have changed the code under test, have the AI tool try it again. Greyed out while the AI tool has left no stub"

            Procedure OnButtonClick
                Send ShowLeftStubsWindow of oTestBuilder
            End_Procedure
        End_Object

        Object oReport_lbl is a cFTWebLabel
            Set piColumnIndex to 0
            Set piColumnSpan to 40
            Set piRowIndex to 5
            Set psCaption to "Output Info:"
        End_Object

        // The overview (OverviewLines), after the last Run tests' results; until the first analysis, how it works
        // (SetReportText). It takes the extra height, and scrolls.
        Object oReport_htm is a cFTWebHtmlBox
            Set piColumnIndex to 0
            Set piColumnSpan to 111
            Set piRowIndex to 6
            Set pbFillHeight to True
            Set pbScroll to True
            Set pbServerOnClick to False
            Set pbCopyMenu to True
        End_Object

        Object oOutput_fm is a cBuilderWebForm
            Set piColumnIndex to 0
            Set piColumnSpan to 95
            Set piRowIndex to 8
            Set psLabel to "Files go to:"
            Set piLabelOffset to 104
            Set pbReadOnly to True
            Set psToolTip to "The folder '2. Write test stubs' writes to: the report, AGENTS.md, and the new stubs in its Stubs subfolder. When 'New stubs go' is set to 'kept with the tests', the workspace's test files are in this folder too."
        End_Object

        Object oOpen_btn is a cFTWebButton
            Set piColumnIndex to 95
            Set piColumnSpan to 16
            Set piRowIndex to 8
            Set psCaption to "Show in Explorer"
            Set psToolTip to "Open this folder in Windows Explorer"

            Procedure OnButtonClick
                String sFolder
                Get psShown of oOutput_fm to sFolder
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

        // Where Write test stubs puts the stubs of the analysed workspace: the answer KeepTestsWanted saves, to see and to
        // change. Changing it changes nothing that was written: the kept folder, its stubs, the workspace file's path and
        // the Use lines stay.
        Object oKeepTests_cf is a cBuilderWebCombo
            Set piColumnIndex to 0
            Set piColumnSpan to 54
            Set piRowIndex to 10
            Set piLabelOffset to 104
            Set psLabel to "New stubs go:"
            Set psToolTip to "What happens to the new stubs that '2. Write test stubs' writes, in a workspace that has tests already. 'Into DFUnitTests\Stubs, kept with the tests': the stubs stay in DFUnitTests\Stubs and become part of the test program - at once when it already compiles the code they test, otherwise when they are filled in. Once a stub is filled in, '4. Run tests' moves it into DFUnitTests with the other tests. 'Into DFUnitTests\Stubs, copied by hand': the stubs are replaced each time you click button 2, and you copy the ones you want into the test program yourself. The choice is saved for each workspace."

            Procedure Combo_Fill_List
                Send Combo_Add_Item CS_BuilderKeepAsk
                Send Combo_Add_Item CS_BuilderKeepYes
                Send Combo_Add_Item CS_BuilderKeepNo
            End_Procedure

            Procedure End_Construct_Object
                Forward Send End_Construct_Object
                Send Combo_Fill_List
                Send ShowValue CS_BuilderKeepAsk
            End_Procedure

            // A choice is saved for the analysed workspace at once
            Procedure OnValueChanged
                String sValue
                If (WorkspaceSettingsFile(oTestBuilder) <> "") Begin
                    Get psShown to sValue
                    Send SaveWorkspaceNumber of oTestBuilder CS_BuilderKeepTestsSetting (If((sValue = CS_BuilderKeepYes), 1, If((sValue = CS_BuilderKeepNo), 2, 0)))
                    Send RefreshNoStubNames of oTestBuilder
                    Send RefreshTopChoices of oTestBuilder
                    Send RefreshNewStubs of oTestBuilder
                    Send UpdateSteps of oTestBuilder
                End
            End_Procedure
        End_Object
    End_Object

    // The Connections file row, a host of its own at the bottom (2026-12-27): its field stretches and its buttons stay at
    // the right edge - in the view's grid the column that stretches lies under the buttons. It always shows: a host
    // that hides and hands its height to oViewHost does not work - anchoring keeps the sizes of the layout, and the
    // next resize of the window put oViewHost back over the row.
    Object oDatabaseHost is a cFTGridHost
        Set Location to 267 0
        Set Size to 26 628
        Set peAnchors to anBottomLeftRight
        Set piColumnCount to 101        // the field's 54, column 54, Choose's 11, Copy's 19 and Test connection's 16
        Set psColumnWidths to "54/minmax(0,1fr)"

            // Database: the connections file the tests log in with (dfconnid=<file>) - chosen, never the application's own
            // by default - and a test of the login (2026-12-27)
            Object oDatabase_fm is a cBuilderWebForm
                Set piColumnIndex to 0
                Set piColumnSpan to 55
                Set piRowIndex to 0
                Set piLabelOffset to 104
                Set psLabel to "Connections file:"
                Set pbReadOnly to True
                Set psToolTip to "The connections file (DFConnId.ini) the test program logs in with when it runs the tests: a copy of the application's, pointing at a test database. With none chosen, the test program logs in nowhere, and the tests that need the database are skipped. The choice is saved for each workspace."
            End_Object

            Object oChooseDb_btn is a cFTWebButton
                Set piColumnIndex to 55
                Set piColumnSpan to 11
                Set piRowIndex to 0
                Set psCaption to "Choose..."
                Set psCSSClass to "ftbtn ftg-folderopen"
                Set psToolTip to "Choose the connections file (DFConnId.ini) the tests log in with"

                Procedure OnButtonClick
                    Send ChooseConnectionsFile of oTestBuilder
                End_Procedure
            End_Object

            Object oCopyDb_btn is a cFTWebButton
                Set piColumnIndex to 66
                Set piColumnSpan to 19
                Set piRowIndex to 0
                Set psCaption to "Copy DFConnId.ini..."
                Set psToolTip to "Copy the application's own DFConnId.ini into the builder's folder and choose it for the tests - then change the database name in the copy to a test database"

                Procedure OnButtonClick
                    Send MakeTestConnectionsFile of oTestBuilder
                End_Procedure
            End_Object

            Object oTestDb_btn is a cFTWebButton
                Set piColumnIndex to 85
                Set piColumnSpan to 16
                Set piRowIndex to 0
                Set psCaption to "Test connection"
                Set psToolTip to "Compile the test program and let it log in with the chosen connections file - no test runs. A test program without a database login gets one first, when you say so."

                Procedure OnButtonClick
                    Send TestDatabaseLogin of oTestBuilder
                End_Procedure
            End_Object
    End_Object

    // The buttons' enabled states, kept current while the program is idle (RefreshButtons) - below the hosts, as it
    // names their buttons
    Object oButtonsIdle is a cIdleHandler
        Set pbEnabled to True
        Procedure OnIdle
            Send RefreshButtons of oTestBuilder
        End_Procedure
    End_Object

    Procedure End_Construct_Object
        String sSws
        Forward Send End_Construct_Object
        Get UserSettingText of oBuilderSettings CS_BuilderWorkspace "" to sSws
        Send ShowWorkspace sSws
        Send SetReportText (HowItWorksText(oSteps))
        // Before the first analysis only the workspace and the four steps show
        Send UpdateOptions
        // The view's ground is the FlexTron ground its host paints (FTWebBg), in both themes, as a FlexTron dialog's is
        // (cFTModalPanel): no native grey shows at its edges
        Set Color     to (FTWebBg())
        Set TextColor to (FTThemeInk())
        Send SetNextText " Choose the workspace's .sws file, and click '1. Analyze'."
    End_Procedure

End_Object

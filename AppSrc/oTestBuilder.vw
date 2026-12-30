// oTestBuilder.vw - DFUnitTestBuilder's one page: pick a workspace, Analyze it, read the report, and write test stubs
// for its riskiest methods.
//
// The four steps are numbered on the buttons, 1. Analyze to 4. Run tests, and the Next line under them says what to
// do now; until the first analysis the report shows how it works. Step 2 is Set up test program for a workspace
// without one, else Write test stubs.
//
// Analyze reads the workspace and shows an overview below; 'Show methods...' opens its lists of methods, one at a
// time, in a window of their own (BuilderMethodsDialog.dg); nothing is written. Write test stubs writes the whole report
// into the workspace's DFUnitTests folder and the stubs into its Stubs folder - the last run's files there go to the
// Recycle Bin first, unless the workspace keeps its tests there - and changes no source file; the folder shows under
// the buttons, and Open shows it in Explorer. The combo says how many of the
// riskiest methods are named first in the report and get a stub. Set up test program gives a workspace without a
// DFUnit test program one, ready to build, after a Yes: it changes the workspace file. Both write AGENTS.md beside the
// stubs, and Fill in stubs starts the AI coding tool chosen under it on them, after a Yes. The last workspace
// is remembered.
Use cRDCView.pkg
Use cFTGridHost.pkg                 // the host of every control - a grid of 8 px columns (RDCFlexTron)
Use FTAllWebControlClasses.pkg      // cFTWebButton, cFTWebLabel, cFTWebHtmlBox
Use cBuilderWebControls.pkg         // cBuilderWebForm, cBuilderWebCombo: the fields and combos, with the value they show
Use FTMarkupBuilders.pkg            // FTHtmlEscape - the report's and the Next line's text in their HTML
Use cvFileDialogs.pkg               // vSelect_File (vWin32fh)
Use BuilderTheme.pkg                // BuilderDarkView, FTInfoBox
Use cTestBuilder.pkg
Use RefactorFileIO.pkg              // rfFileSearchRecursive - DFSourceReader
Use cBuilderSettings.pkg            // the settings files - oBuilderSettings is made in DFUnitTestBuilder.src
Use Windows.pkg
Use cTimer.pkg                      // oAIWatch_tmr
Use cRDCAsyncProcess.pkg            // oAIProcess: the AI tool's window, started with its handle kept - RDCToolsLib

Define CS_BuilderWorkspace for "Workspace"
// CS_BuilderAIGivenStubs and CS_BuilderAIGivenEnded are in cTestBuilder.pkg: the window of the stubs the AI tool left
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

    // The last analysis, and the .sws it was made of ("" = none yet)
    Property tBuilderResult pResult
    Property String psAnalyzed ""
    // The last Run tests' results, shown above the report until another workspace is analyzed
    Property String[] pasTestResults
    // True when the workspace has a test program to compile - Run tests is enabled only then
    Property Boolean pbHasTestProgram False
    // True when step 2 can set up a test program in the workspace (CanSetUpTestProgram: a DataFlex 26 workspace).
    // False for one of an earlier release: step 2 writes test stubs there, even without a test program (2026-12-18:
    // a DataFlex 25 workspace was offered Set up test program, refused it, and was never offered anything else)
    Property Boolean pbCanSetUp True
    // The other workspace file in the folder that has the test program, when this one has none (OtherTestWorkspace), full
    // path; "" when there is none. Step 2 then offers to open that one (Nils 2026-12-30)
    Property String psTestWorkspace ""
    // For the Next line: the stubs still with a TODO (-1 = not known: set up since the last analysis), the last
    // Run tests' failed tests (-1 = none run yet, -2 = the tests did not run), and the folder Write test stubs wrote
    // into since the last analysis ("" = none)
    Property Integer piPendingStubs 0
    // What the Next line says of the stubs with a TODO that piPendingStubs does not count: for methods the builder no
    // longer lists (OffListStubsText); "" for none
    Property String psOffListStubs ""
    // For buttons 2 and 3 (Step2HasWork, Step3HasWork): how many stubs '2. Write test stubs' would write now for the
    // choice under it (NewStubCount; -1 = not known: it asks first, or there is no analysis), how many it wrote by
    // that choice since the last analysis into the folder it replaces at each run, and the stub files that wait there
    // to be copied in (WaitingStubFiles)
    Property Integer piNewStubs -1
    // The methods Write test stubs gives no stub (NoStubNames), read once per analysis and write; known only when
    // pbNoStubKnown (RefreshNoStubNames)
    Property String[] pasNoStub
    Property Boolean pbNoStubKnown False
    // True for the RefreshTopChoices of an analysis: with no choice saved it picks the smallest that writes a stub.
    // After a write the choice made stays.
    Property Boolean pbPickTop False
    Property Integer piWrittenTop 0
    Property Integer piWaitingStubs 0
    Property Integer piLastFailed -1
    // The last Run tests' known bugs: failing tests marked // Shows a bug: - not counted in piLastFailed - and those
    // tests, for 'Found bugs...' (FoundBugs)
    Property Integer piKnownBugs 0
    Property tBuilderTestFailure[] paFoundBugs
    Property String psStubsWritten ""
    // For the Next line: step 3 started an AI tool since the last analysis or Run tests - which, and for what ("" = not)
    Property String psAIStarted ""
    // ...and that it has said it is done (AIDone.txt, CheckAIDone), or that its window was closed ("" = neither)
    Property String psAIFinished ""
    // The workspace (.sws) step 3 last started an AI tool for, to fill in stubs ("" = none since this program
    // started). The stubs it was given, and whether it has finished, are saved per workspace in the user's settings
    // (AIGivenStubs, AIGivenEnded): a builder closed and started again still knows them (2026-12-24).
    Property String psAIGivenSws ""
    // The record of the Add more tests round the AI tool step 3 started works on (MoreRecordFile); "" for another step.
    // When the tool says it has finished, the round's file says so (MarkMoreRoundFinished).
    Property String psAIMoreRecord ""
    // The stubs that AI tool was given and left, from the last analysis (LeftStubsOf): '3. Fill in stubs' does not
    // count them - it would give it the same stubs again - and 'Stubs left...' shows them, for the user to decide.
    // 2026-12-25: until then only when it had left every stub it was given, and the Instructions line only said so.
    Property tBuilderLeftStub[] paLeftStubs
    // The file the AI tool writes when it is done, the tool as the Next line names it, and whether its window is
    // watched (oAIProcess started it) - set when step 3 starts it
    Property String psAIDoneFile ""
    // The report as it was before the last done file's summary went on top, and when: a second summary within a minute
    // replaces that one (CheckAIDone) - Codex may write the file itself, and its notify script then writes it again
    Property String psReportBeforeDone ""
    Property DateTime pdtDoneAt
    Property String psAIToolStarted ""
    Property Boolean pbAIWindowWatched False
    // An AI tool step 3 started still works (2026-12-26): from its start until it says it has finished (AIDone.txt) or
    // its window is closed - kept apart from psAIStarted, which an analysis and Run tests clear while it still works.
    // While it is True, the Next box shows a line about it (SetNextText) and steps 1 to 4 ask before they start
    // (AIWorkingAllows). The minutes that line last showed, so the AI watch's timer pushes it again only when they change.
    Property Boolean pbAIWorking False
    Property DateTime pdtAIWorkingSince
    Property Integer piAIWorkingMinutesShown -1
    // The Next line's text as SetNextText was last given it, to push it again with that line
    Property String psNextShown ""
    // The workspace's Filelist.cfg kept aside while an AI tool runs - it runs the tests itself - and its path
    // (SaveFilelistCopy): put back when the tool is done, if a test changed it (FilelistAfterAI)
    Property String psAIFilelistCopy ""
    Property String psAIFilelist ""
    // True when no choice under button 2 writes a new stub, not even All (RefreshTopChoices): the box is greyed out
    Property Boolean pbTopWritesNone False
    // True while RefreshTopChoices refills the box under button 2 - its OnChange then saves nothing
    Property Boolean pbFillingTop False
    // The analysed workspace's test groups that run only when asked for (OnRequestTestGroups), and True while
    // RefreshAlsoRun fills the box under '4. Run tests' (its OnChange then saves nothing)
    Property String[] pasOnRequestGroups
    Property Boolean pbFillingAlsoRun False
    // The AI coding tool step 3 starts (one of AIToolNames), the command line typed for Other..., and True while
    // the box under '3. Fill in stubs' is set from them (its OnChange then saves nothing). Saved for every workspace.
    Property String psFillInTool CS_BuilderAIToolClaude
    Property String psFillInCommand ""
    Property Boolean pbFillingFillIn False
    // The report's text, as SetReportText last showed it - the box holds it as HTML
    Property String psReportText ""

    Object oBuilder is a cTestBuilder
    End_Object

    // ---- The steps ------------------------------------------------------------------------------------------------

    // How far down the riskiest methods a choice of iWanted new stubs goes (TopForNewStubs): past the methods that
    // have a test or a stub already, to iWanted that have neither. iWanted itself while those are not known
    // (pbNoStubKnown).
    Function TopForWanted Integer iWanted Returns Integer
        tBuilderResult Analysis
        If (pbNoStubKnown(Self) = False) Begin
            Function_Return iWanted
        End
        Get pResult to Analysis
        Function_Return (TopForNewStubs(oBuilder, Analysis, iWanted, pasNoStub(Self)))
    End_Function

    // How many of the riskiest methods the choice under button 2 covers: for a number N, as far down the list as it
    // takes to reach N methods without a test or a stub (TopForWanted); for All, every method worth a test.
    Function TopWanted Returns Integer
        tBuilderResult Analysis
        String sValue
        Get psShown of (oTop_cf(oViewHost(Self))) to sValue
        If (Left(Trim(sValue), 3) = "All") Begin
            Get pResult to Analysis
            Function_Return (SizeOfArray(Analysis.aRisk))
        End
        Function_Return (TopForWanted(Self, Integer(Left(Trim(sValue), (Pos(" ", Trim(sValue) + " ") - 1)))))
    End_Function

    // The stubs with a TODO that '3. Fill in stubs' gives the AI tool: those it has not been given and left
    // (piPendingStubs less paLeftStubs). -1 when not known: written or set up since the last analysis.
    Function FreshPendingStubs Returns Integer
        Integer iFresh
        If (piPendingStubs(Self) = -1) Begin
            Function_Return -1
        End
        Move (piPendingStubs(Self) - SizeOfArray(paLeftStubs(Self))) to iFresh
        Function_Return (If((iFresh < 0), 0, iFresh))
    End_Function

    // Whether stubs wait to be filled in before Add more tests: some have a TODO that the AI tool has not been given
    // and left (FreshPendingStubs). Stubs just written (-1, not counted yet) always wait: they are new, the AI tool has
    // not seen them (2026-12-25: 3 stubs written, and button 3 said Add more tests). Fix found bugs does not wait for
    // them (IsFixBugsStep).
    Function StubsWait Returns Boolean
        Function_Return (FreshPendingStubs(Self) <> 0)
    End_Function

    // The stubs (PendingStubNames) the last AI tool step 3 started to fill in stubs for the workspace sSws was given
    Function AIGivenStubs String sSws Returns String[]
        String[] asNone
        String sSaved
        Get UserSettingText of oBuilderSettings (CS_BuilderAIGivenStubs + " " + sSws) "" to sSaved
        If (Trim(sSaved) = "") Begin
            Function_Return asNone
        End
        Function_Return (StrSplitToArray(sSaved, ","))
    End_Function

    // True when step 3 is Add more tests: the last Run tests had no failure to check, no stub waits to be filled in
    // (StubsWait), no stubs wait to be copied in, and some tested methods decide more than their tests try - by more than
    // CI_BuilderMoreWorthPerTest decisions a test (aMoreRounds; aMore has the others too).
    Function IsMoreTestsStep Returns Boolean
        tBuilderResult Analysis
        Get pResult to Analysis
        Function_Return (pbHasTestProgram(Self) and piLastFailed(Self) = 0 and StubsWait(Self) = False and psStubsWritten(Self) = "" and SizeOfArray(Analysis.aMoreRounds) > 0)
    End_Function

    // Whether step 3 is Fix found bugs: every failing test of the last run is a known bug (// Shows a bug:), the test
    // program compiles, and no stubs wait to be copied in. Before Fill in stubs and Add more tests: a bug found is
    // fixed first. 2026-12-17: until then nothing helped with a found bug - the code had to be changed by hand.
    // 2026-12-25: stubs with a TODO no longer hold it back - in RDCToolsLib 14 stubs that wait for a change in the
    // code under test kept 6 found bugs from being offered.
    Function IsFixBugsStep Returns Boolean
        Boolean bCompileErrors
        Get HasCompileErrors to bCompileErrors
        Function_Return (pbHasTestProgram(Self) and piKnownBugs(Self) > 0 and bCompileErrors = False and piLastFailed(Self) = 0 and psStubsWritten(Self) = "")
    End_Function

    // 'Stubs left...': the window of the stubs the AI tool was given and left (BuilderLeftStubsDialog.dg). When it
    // changed a file or the settings - 'No test', 'Give to the AI tool again' - the workspace is analyzed again, so
    // the buttons, the Instructions line and the report count what is left.
    Procedure ShowLeftStubsWindow
        tBuilderResult Analysis
        Boolean bChanged bOk
        Get pResult to Analysis
        If (SizeOfArray(paLeftStubs(Self)) = 0 or psAnalyzed(Self) = "") Begin
            Procedure_Return
        End
        Get ShowLeftStubs (oBuilder(Self)) (paLeftStubs(Self)) Analysis.WS.sHome (psAnalyzed(Self)) (NotTestedFile(oBuilder, Analysis.WS)) (NewStubsFolder(oBuilder, Analysis.WS.sHome)) to bChanged
        If (bChanged) Begin
            Get AnalyzeWorkspace to bOk
        End
    End_Procedure

    // The overview in the report box - after the last Run tests' results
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
        Send SetReportText (StrJoinFromArray(asLines, (Character(13) + Character(10))))
    End_Procedure

    // Back to how the window starts, before any analysis: another workspace is in the field (2026-12-17: the last
    // workspace's analysis, step labels, report and choices stayed until Analyze). psAnalyzed first, so the choices'
    // OnChange saves nothing into the last workspace's settings.
    Procedure ResetForWorkspace
        tBuilderResult NoResult
        tBuilderTestFailure[] aNoBugs
        tBuilderLeftStub[] aNoLeft
        String[] asNone
        String sHowItWorks

        Set psAnalyzed to ""
        Set pResult to NoResult
        Set pasTestResults to asNone
        Set pbHasTestProgram to False
        Set pbCanSetUp to True
        Set psTestWorkspace to ""
        Set piPendingStubs to 0
        Set psOffListStubs to ""
        Set piNewStubs to -1
        Set pasNoStub to asNone
        Set pbNoStubKnown to False
        Set piWrittenTop to 0
        Set piWaitingStubs to 0
        Set piLastFailed to -1
        Set piKnownBugs to 0
        Set paFoundBugs to aNoBugs
        Set psStubsWritten to ""
        Set psAIStarted to ""
        Set psAIFinished to ""
        Set paLeftStubs to aNoLeft
        Set pbTopWritesNone to False
        Set pasOnRequestGroups to asNone
        Set pasCompileErrors of oBuilder to asNone
        Set psCompileMoved of oBuilder to ""
        Set psCompileTried of oBuilder to ""
        Set pasUseTriedFailed of oBuilder to asNone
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
        // the Get form: HowItWorksText is defined further down
        Get HowItWorksText to sHowItWorks
        Send SetReportText sHowItWorks
        Send UpdateSteps
    End_Procedure

    // The workspace in the field, analyzed; False when there is none or it could not be read (the report says why).
    Function AnalyzeWorkspace Returns Boolean
        tBuilderWorkspace WS
        tBuilderResult Analysis
        tBuilderTestFailure[] aNoBugs
        tBuilderLeftStub[] aNoLeft aStubs aAsked
        String[] asNone asDone
        String sSws sSettings
        Integer iSeconds iMoved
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
        Get Analyze of oBuilder WS to Analysis
        If (WS.sError = "") Begin
            Send SaveUserSettingNumber of oBuilderSettings ("AnalyzeSeconds " + sSws) (SpanTotalSeconds(CurrentDateTime() - dtStart))
        End
        Set phoRunPanel of oBuilder to 0
        Send Cursor_Ready of Cursor_Control
        If (sSws <> psAnalyzed(Self)) Begin
            Set pasTestResults to asNone
            Set piLastFailed to -1
            Set piKnownBugs to 0
            Set paFoundBugs to aNoBugs
            Set pasCompileErrors of oBuilder to asNone
            Set psCompileMoved of oBuilder to ""
            Set psCompileTried of oBuilder to ""
            Set pasUseTriedFailed of oBuilder to asNone
        End
        Set pResult to Analysis
        Set psAnalyzed to sSws
        // Up to 1.3.0 the workspace's choices were in the registry: they move into its settings file, the first time
        If (WS.sError = "") Begin
            Get WorkspaceSettingsFile to sSettings
            Get MoveOldWorkspaceSettings of oBuilderSettings sSettings Analysis.WS.sSwsFile to iMoved
        End
        // Run tests needs a test program to compile: Set up test program writes one
        Set pbHasTestProgram to (WS.sError = "" and ExistingTestProgram(oBuilder, Analysis) <> "")
        Set pbCanSetUp to (WS.sError = "" and CanSetUpTestProgram(oBuilder, Analysis.WS.sSwsFile))
        Set psTestWorkspace to (OtherTestWorkspace(oBuilder, Analysis))
        // the stubs the builder still asks to fill in: not those for a method it no longer lists (StubsOnRiskList, 2026-12-27)
        Get PendingStubs of oBuilder Analysis.asFiles to aStubs
        Get StubsOnRiskList of oBuilder Analysis aStubs to aAsked
        Set piPendingStubs to (SizeOfArray(aAsked))
        Set psOffListStubs to (OffListStubsText(oBuilder, aStubs, aAsked))
        Set psStubsWritten to ""
        Set psAIStarted to ""
        Set psAIFinished to ""
        Set piWrittenTop to 0
        Set piWaitingStubs to 0
        If (WS.sError = "") Begin
            Set piWaitingStubs to (SizeOfArray(WaitingStubFiles(oBuilder, WS.sHome, Analysis.asFiles)))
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
            Set psAIStarted to "The AI tool was started by this program before."
            Set psAIFinished to "The AI tool has finished, and what it says it did is at the top of the report."
            Send SaveUserSettingNumber of oBuilderSettings (CS_BuilderAIGivenEnded + " " + sSws) 1
        End
        // The stubs the AI tool left (LeftStubsOf): those with a // Left: line, and - once the AI tool step 3 started to
        // fill in stubs has finished - those it was given that still have a TODO. Button 3 does not count them, and
        // 'Stubs left...' shows them.
        Set paLeftStubs to aNoLeft
        If (WS.sError = "") Begin
            If (UserSettingNumber(oBuilderSettings, (CS_BuilderAIGivenEnded + " " + sSws), 0) = 1) Begin
                Set paLeftStubs to (LeftStubsOf(oBuilder, AIGivenStubs(Self, sSws), StubsOnRiskList(oBuilder, Analysis, PendingStubs(oBuilder, Analysis.asFiles))))
            End
            Else Begin
                Set paLeftStubs to (LeftStubsOf(oBuilder, asNone, PendingStubs(oBuilder, Analysis.asFiles)))
            End
        End
        Send UpdateSteps
        Send ShowReport
        If (SizeOfArray(asDone) > 0) Begin
            Send SetReportText (StrJoinFromArray(asDone, (Character(13) + Character(10))) + Character(13) + Character(10) + psReportText(Self))
        End
        // Closed once the report shows: it takes a moment too
        Send Stop_StatusPanel of oBuilderRunPanel
        If (WS.sError <> "") Begin
            Function_Return False
        End
        Send SaveUserSettingText of oBuilderSettings CS_BuilderWorkspace sSws
        Send OfferOldFolderRemoval
        Function_Return True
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

        Get pResult to Analysis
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
        Set pResult to Analysis
        Send ShowReport
    End_Procedure

    Procedure WriteTestStubs
        tBuilderResult Analysis
        String[] asLog asNone
        String sSws sFolder sProgram sKept sRoot
        Integer iTop iAdded iPromoted iKeepSaved
        Boolean bOk bKeep bMoved bFolders

        Get psShown of (oWorkspace_fm(oWorkspaceHost(Self))) to sSws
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
        Send ShowValue of (oOutput_fm(oViewHost(Self))) (If((sKept <> ""), sKept, sFolder))
        // Kept tests are in the test program already: nothing to copy in - the stubs wait to be filled in. The stubs the
        // AI tool left stay left (paLeftStubs): the new ones are what '3. Fill in stubs' is for now.
        If (bOk and sKept <> "") Begin
            Set piPendingStubs to -1
        End
        Else If (bOk) Begin
            Set psStubsWritten to sFolder
            Set piWrittenTop to iTop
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
        If (psAnalyzed(Self) = "") Begin
            Function_Return ""
        End
        Get pResult to Analysis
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

    // The groups the the box under '4. Run tests' choice sChoice stands for: none, one, or all of pasOnRequestGroups.
    Function AlsoRunGroups String sChoice Returns String[]
        String[] asGroups asChosen
        Get pasOnRequestGroups to asGroups
        If (sChoice = CS_BuilderAlsoRunAll) Begin
            Function_Return asGroups
        End
        If (Left(sChoice, Length(CS_BuilderAlsoRunGroup)) = CS_BuilderAlsoRunGroup) Begin
            Move (Mid(sChoice, (Length(sChoice) - Length(CS_BuilderAlsoRunGroup)), (Length(CS_BuilderAlsoRunGroup) + 1))) to asChosen[0]
        End
        Function_Return asChosen
    End_Function

    // the box under '4. Run tests' offers the analysed workspace's test groups that run only when asked for, and shows its saved
    // choice; the builder runs those groups too (pasAlsoRunGroups).
    Procedure RefreshAlsoRun
        tBuilderResult Analysis
        String[] asGroups
        String sSaved sChoice
        Integer iItem iCount

        Get pResult to Analysis
        Get OnRequestTestGroups of oBuilder Analysis (ExistingTestProgram(oBuilder, Analysis)) to asGroups
        Set pasOnRequestGroups to asGroups
        Get WorkspaceText CS_BuilderAlsoRunSetting "" to sSaved
        // A choice saved under the old names (until 2026-12-12, and "Plus group: " until 2026-12-29)
        If (Left(sSaved, 7) = "Group: ") Begin
            Move (CS_BuilderAlsoRunGroup + Mid(sSaved, (Length(sSaved) - 7), 8)) to sSaved
        End
        If (Left(sSaved, 12) = "Plus group: ") Begin
            Move (CS_BuilderAlsoRunGroup + Mid(sSaved, (Length(sSaved) - 12), 13)) to sSaved
        End
        If (sSaved = "All of these groups" or sSaved = "Plus all groups") Begin
            Move CS_BuilderAlsoRunAll to sSaved
        End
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
        Set pasAlsoRunGroups of oBuilder to (AlsoRunGroups(Self, sChoice))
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
        Get pResult to Analysis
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
        Get pResult to Analysis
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
        Get pResult to Analysis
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
        Get pResult to Analysis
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
        Get pResult to Analysis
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
        String sSws sFolder sCRLF sExisting sNo sWarning
        Integer iResult iAnswer iState
        Boolean bInstall bOk

        Move (Character(13) + Character(10)) to sCRLF
        Get psShown of (oWorkspace_fm(oWorkspaceHost(Self))) to sSws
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
            Set psAnalyzed to ""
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
        Get SetUpTestProgram of oBuilder Analysis (TopWanted(Self)) bInstall (&asLog) to iResult
        Send Stop_StatusPanel of oBuilderRunPanel
        Send Cursor_Ready of Cursor_Control
        If (iResult <> CI_BuilderSetUpRefused and iResult <> CI_BuilderSetUpHasProgram) Begin
            Send ShowValue of (oOutput_fm(oViewHost(Self))) sFolder
        End
        // The workspace file has changed: the next step analyzes it again
        If (iResult = CI_BuilderSetUpDone or iResult = CI_BuilderSetUpNotInstalled) Begin
            Set psAnalyzed to ""
            Set pbHasTestProgram to True
            Set piPendingStubs to -1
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

    // Whether the last compile of the test program had errors (pasCompileErrors): '3. Fix compile errors' then.
    Function HasCompileErrors Returns Boolean
        Function_Return (SizeOfArray(pasCompileErrors(oBuilder)) > 0)
    End_Function

    // The AI tool chosen under the box under '3. Fill in stubs' as a sentence names it: "Claude Code" - "the AI tool" for Other...
    Function AIToolShown Returns String
        If (psFillInTool(Self) = CS_BuilderAIToolOther) Begin
            Function_Return "the AI tool"
        End
        Function_Return (psFillInTool(Self))
    End_Function

    // ...and at the start of a sentence: "Claude Code", "The AI tool".
    Function AIToolSubject Returns String
        String sShown
        Get AIToolShown to sShown
        Function_Return (Uppercase(Left(sShown, 1)) + Right(sShown, (Length(sShown) - 1)))
    End_Function

    // ...and as step 3's button names it: "Claude Code", "AI tool".
    Function AIToolLabel Returns String
        If (psFillInTool(Self) = CS_BuilderAIToolOther) Begin
            Function_Return "AI tool"
        End
        Function_Return (psFillInTool(Self))
    End_Function

    // The command line of Other... asked for, the last one shown: True when one is given, and saved
    // (psFillInCommand). CS_BuilderPromptMark marks where the tool takes its first instruction.
    Function AskOwnCommand Returns Boolean
        String sCommand sBody
        Boolean bYes
        Get psFillInCommand to sCommand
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
        Set psFillInCommand to (Trim(sCommand))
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
        String[] asFolders asLog
        String sSws sFolder sPrompt sCommand sTool sCRLF sComSpec sGit sProgram sTestFolder sTitle sAsk sReads sAsks sStarts
        Integer iAnswer iRecorded
        Boolean bOk bMore bStarted bFix
        String sDone sScript

        Move (Character(13) + Character(10)) to sCRLF
        Get psShown of (oWorkspace_fm(oWorkspaceHost(Self))) to sSws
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
        Send ShowRunStep of oBuilderRunPanel ("Fill in with " + AIToolLabel(Self)) ("Writing " + CS_BuilderAgentsFile + ", the instructions for the AI...") ""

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
                    Get WriteAgentFiles of oBuilder Analysis (TopWanted(Self)) sTestFolder sProgram (&asLog) to bOk
                    Get AgentsFolder of oBuilder asFolders to sFolder
                End
            End
        End
        // Else the builder's own folder - made for Add more tests, which needs no stubs
        Get IsMoreTestsStep to bMore
        Get IsFixBugsStep to bFix
        If (bFix) Begin
            Move False to bMore
        End
        If (sFolder = "") Begin
            Get StubFolder of oBuilder Analysis.WS.sHome to sTestFolder
            Move sTestFolder to asFolders[0]
            Get AgentsFolder of oBuilder asFolders to sFolder
            If (sFolder = "" and (bMore or bFix)) Begin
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

        If (HasCompileErrors(Self)) Begin
            Get CompilePrompt of oBuilder sFolder Analysis.WS.sHome to sPrompt
            Move "Fix compile errors" to sTitle
            Move (AIToolSubject(Self) + " can fix the test files that stop the test program compiling - not the code under test.") to sAsk
            Move " - the compile errors are listed there first - and does what it says." to sReads
        End
        Else If (piLastFailed(Self) > 0) Begin
            Get CheckPrompt of oBuilder sFolder Analysis.WS.sHome to sPrompt
            Move "Check failing tests" to sTitle
            Move (AIToolSubject(Self) + " can check the failing tests for you: fix a test that is wrong, and mark one that shows a bug in the code under test.") to sAsk
            Move " - the failing tests are listed there first - and does what it says." to sReads
        End
        Else If (bFix) Begin
            Get FixBugsPrompt of oBuilder sFolder Analysis.WS.sHome to sPrompt
            Move "Fix found bugs" to sTitle
            Move ("Careful: this step changes the code under test - the workspace's own code, not only test files." + sCRLF + sCRLF + ;
                AIToolSubject(Self) + " can fix the " + If((piKnownBugs(Self) = 1), "bug a test found", (String(piKnownBugs(Self)) + " bugs the tests found")) + ;
                ": for each it changes the method under test - the smallest change that makes its test pass - and takes the test's // Shows a bug: mark away. A bug it is not sure of, it leaves. Look at each change before you keep it.") to sAsk
            Move " - the bugs are listed there under Found bugs - and does what it says." to sReads
        End
        Else If (bMore) Begin
            Get MorePrompt of oBuilder sFolder Analysis.WS.sHome to sPrompt
            Move "Add more tests" to sTitle
            Move (AIToolSubject(Self) + " can add more tests for you: for the tested methods with many branches and few tests - more If, Case and loop branches than tests that call them by name.") to sAsk
            Move (" - the methods are listed there under Methods that need more tests, at most " + String(CI_BuilderMoreTop) + " - and adds a test for each way through them that no test takes yet.") to sReads
        End
        Else Begin
            Get FillPrompt of oBuilder sFolder Analysis.WS.sHome to sPrompt
            Move "Fill in the stubs" to sTitle
            Move (AIToolSubject(Self) + " can fill in the test stubs for you.") to sAsk
            Move " and fills in the stubs, riskiest first." to sReads
        End
        Move (rfSetClipboardText(sPrompt)) to bOk
        Get psFillInTool to sTool
        If (sTool = CS_BuilderAIToolOther and Trim(psFillInCommand(Self)) = "") Begin
            If (AskOwnCommand(Self) = False) Begin
                Procedure_Return
            End
        End
        Get AIToolCommandLine of oBuilder sTool (psFillInCommand(Self)) to sCommand
        If (sCommand = "") Begin
            Send FTInfoBox (sTool + " was not found on this computer, so it cannot be started from here. Choose another AI tool in the 'Tool used to Fill in stubs' box - or choose Other... there, and type the command line that starts it." + sCRLF + sCRLF + ;
                "Any AI coding tool can do it: start it in the workspace folder, " + Analysis.WS.sHome + ", and give it this instruction - it is copied already, ready to paste:" + sCRLF + sCRLF + ;
                sPrompt + sCRLF + sCRLF + ;
                "The instructions it reads are in " + sFolder + CS_BuilderAgentsFile + ".") sTitle
            Procedure_Return
        End
        // A command line typed under Other... is run as it is: a program that is not there only showed "is not
        // recognized" in the console window, while this window took the tool as started (2026-12-21)
        If (sTool = CS_BuilderAIToolOther and AIOwnCommandFound(oBuilder, sCommand) = False) Begin
            Send FTInfoBox ("The program the command line under Other... starts, " + AIOwnCommandProgram(oBuilder, sCommand) + ", was not found on this computer, so it is not started." + sCRLF + sCRLF + ;
                "Install it, or correct the command line: choose Other... in the 'Tool used to Fill in stubs' box again to type it. The program must be on the PATH, or give its full path in double quotes." + sCRLF + sCRLF + ;
                "Any AI coding tool can do it: start it in the workspace folder, " + Analysis.WS.sHome + ", and give it this instruction - it is copied already, ready to paste:" + sCRLF + sCRLF + ;
                sPrompt + sCRLF + sCRLF + ;
                "The instructions it reads are in " + sFolder + CS_BuilderAgentsFile + ".") sTitle
            Procedure_Return
        End

        Move "" to sGit
        If (InGitRepository(oBuilder, Analysis.WS.sHome) = False) Begin
            Move ("Careful: the workspace is not in a git repository, so what " + AIToolShown(Self) + " changes cannot easily be seen or undone. Work on a copy of the workspace, or put it in git first." + sCRLF + sCRLF) to sGit
        End
        // What it asks before it acts is Claude Code's known way; every other tool has settings of its own
        If (sTool = CS_BuilderAIToolClaude) Begin
            Move " Before each change and each command it asks you, in that window. It uses your Claude plan or account, and the model set in Claude Code - type /model in its window to change it." to sAsks
        End
        Else Begin
            Move (" How much it asks you first, before a change or a command, depends on " + If((sTool = CS_BuilderAIToolOther), "the tool", sTool) + " and its settings - you answer in that window.") to sAsks
        End
        // Copilot's own choice, 'auto', picked a small fast model every time (2026-12-12): it wrote one easy test per method
        If (sTool = CS_BuilderAIToolCopilot) Begin
            Move (sAsks + " Copilot chooses its model itself unless told ('auto'), and may pick a small, fast one that writes thinner tests: type /model in its window to choose a stronger one, or /config model to make it the default.") to sAsks
        End
        If (sCommand contains CS_BuilderPromptMark) Begin
            Move ("It opens in a new window, in " + Analysis.WS.sHome + ", and starts with this instruction:") to sStarts
        End
        Else Begin
            Move ("It opens in a new window, in " + Analysis.WS.sHome + ". Its command line has no " + CS_BuilderPromptMark + ", so paste this instruction into it - it is copied:") to sStarts
        End
        Get FTYesNoBox (sAsk + sCRLF + sCRLF + ;
            sStarts + sCRLF + sCRLF + ;
            sPrompt + sCRLF + sCRLF + ;
            "It reads " + sFolder + CS_BuilderAgentsFile + sReads + sAsks + sCRLF + sCRLF + ;
            sGit + ;
            "The instruction is also copied, so you can paste it into another AI coding tool instead." + sCRLF + sCRLF + ;
            "Start " + AIToolShown(Self) + " now?" + sCRLF + ;
            "Yes - start it." + sCRLF + ;
            "No - do not start it.") sTitle (If((sGit = "" and bFix = False), MB_DEFBUTTON1, MB_DEFBUTTON2)) to iAnswer
        If (iAnswer <> MBR_Yes) Begin
            Procedure_Return
        End
        // the methods this round gets wait: the next analysis records each once more tests call it, and leaves it out
        Set psAIMoreRecord to ""
        If (bMore and HasCompileErrors(Self) = False and piLastFailed(Self) = 0) Begin
            Get RecordMoreTestsRound of oBuilder Analysis to iRecorded
            Set psAIMoreRecord to (MoreRecordFile(oBuilder, Analysis.WS))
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
        Set psAIDoneFile to sDone
        // Codex said it had written the done file, and had not (2026-12-19): its own notify setting has a script write
        // its last message there at the end of each of its turns (WithCodexNotify)
        If (sTool = CS_BuilderAIToolCodex) Begin
            Get WriteAIDoneScript of oBuilder to sScript
            Move (WithCodexNotify(oBuilder, sCommand, sScript, sDone)) to sCommand
        End
        Set psReportBeforeDone to ""
        Set psAIFinished to ""
        Set psAIToolStarted to (AIToolSubject(Self))
        // The tool runs the tests too: a test that changes Filelist.cfg must not leave the change behind. A copy
        // left by a tool before, never looked at, is looked at first.
        Send FilelistAfterAI
        Set psAIFilelist to Analysis.WS.sFilelist
        Set psAIFilelistCopy to (SaveFilelistCopy(oBuilder, Analysis.WS.sFilelist))
        // Started with its handle kept, so the window can tell when its window is closed (2026-12-17); if that
        // fails, the way it was started before - then only AIDone.txt says it is done
        Get StartProcess of oAIProcess (Trim(sComSpec)) (AIToolParameters(oBuilder, sCommand, sPrompt)) Analysis.WS.sHome True to bStarted
        If (bStarted = False) Begin
            Send vShellExecute "open" (Trim(sComSpec)) (AIToolParameters(oBuilder, sCommand, sPrompt)) Analysis.WS.sHome
        End
        Set pbAIWindowWatched to bStarted
        Set pbAIWorking to True
        Set pdtAIWorkingSince to (CurrentDateTime())
        Set piAIWorkingMinutesShown to -1
        Set pbEnabled of oAIWatch_tmr to True
        // The stubs a Fill in the stubs round is given: when the tool is done, those the next analysis finds not filled
        // in it left (LeftStubsOf) - AGENTS.md tells it to skip a stub left before, which has a // Left: line
        If (HasCompileErrors(Self) = False and piLastFailed(Self) <= 0 and bFix = False and bMore = False) Begin
            Set psAIGivenSws to (psAnalyzed(Self))
            Send SaveUserSettingText of oBuilderSettings (CS_BuilderAIGivenStubs + " " + psAIGivenSws(Self)) (StrJoinFromArray(PendingStubNames(oBuilder, Analysis.asFiles), ","))
            Send SaveUserSettingNumber of oBuilderSettings (CS_BuilderAIGivenEnded + " " + psAIGivenSws(Self)) 0
        End
        // Nothing the Next line reads changes until the tests run again: say what is going on, and what comes next
        // (2026-12-13: it went on saying "Click 3. Add more tests" while the round ran, and after)
        Set psAIStarted to (AIToolSubject(Self) + " was started in its own window, to " + Lowercase(sTitle) + ".")
        Send UpdateSteps
    End_Procedure

    // Every 2 seconds while an AI tool step 3 started runs (oAIWatch_tmr): when it has written AIDone.txt, its summary
    // goes at the top of the report and the Next line says it has finished; when its window is closed, the Next line
    // says so, and the watching stops.
    // When an AI tool is done: the workspace's Filelist.cfg put back as it was before it started, if a test changed
    // it - the line about it at the top of the report.
    Procedure FilelistAfterAI
        String sLine sReport

        If (psAIFilelistCopy(Self) = "") Begin
            Procedure_Return
        End
        Get PutFilelistBack of oBuilder (psAIFilelist(Self)) (psAIFilelistCopy(Self)) to sLine
        Set psAIFilelistCopy to ""
        If (sLine <> "") Begin
            Get psReportText to sReport
            Send SetReportText (Trim(sLine) + Character(13) + Character(10) + Character(13) + Character(10) + sReport)
        End
    End_Procedure

    // The AI tool step 3 started to fill in stubs has said it is done, or its window was closed: saved for its
    // workspace, so the next analysis compares the stubs left with those it was given (LeftStubsOf)
    Procedure AIGivenEnded
        If (psAIGivenSws(Self) <> "") Begin
            Send SaveUserSettingNumber of oBuilderSettings (CS_BuilderAIGivenEnded + " " + psAIGivenSws(Self)) 1
        End
    End_Procedure

    // How long ago the AI tool that still works was started (pbAIWorking), in seconds and in whole minutes
    Function AIWorkingSeconds Returns Integer
        Function_Return (SpanTotalSeconds(CurrentDateTime() - pdtAIWorkingSince(Self)))
    End_Function

    Function AIWorkingMinutes Returns Integer
        Function_Return (AIWorkingSeconds(Self) / 60)
    End_Function

    Procedure CheckAIDone
        String[] asDone
        String sReport sCRLF sTool
        Boolean bRunning bOk

        Move (Character(13) + Character(10)) to sCRLF
        Get psAIToolStarted to sTool
        If (psAIDoneFile(Self) <> "" and vFilePathExists(psAIDoneFile(Self))) Begin
            Get AIDoneLines of oBuilder (psAIDoneFile(Self)) sTool to asDone
            Move (rfDeleteFile(psAIDoneFile(Self))) to bOk
            If (SizeOfArray(asDone) > 0) Begin
                Get psReportText to sReport
                // the same stop said twice - by Codex and by its notify script - shows once: the second replaces the first
                If (psReportBeforeDone(Self) <> "" and SpanTotalSeconds(CurrentDateTime() - pdtDoneAt(Self)) < 60) Begin
                    Get psReportBeforeDone to sReport
                End
                Set psReportBeforeDone to sReport
                Set pdtDoneAt to (CurrentDateTime())
                Send SetReportText (StrJoinFromArray(asDone, sCRLF) + sCRLF + sReport)
            End
            Set psAIFinished to (sTool + " has finished - what it says it did is at the top of the report.")
            Set pbAIWorking to False
            Send AIGivenEnded
            // an Add more tests round that it finished counts, even with no test added (MoreRoundSettled)
            If (psAIMoreRecord(Self) <> "") Begin
                Get MarkMoreRoundFinished of oBuilder (psAIMoreRecord(Self)) to bOk
                Set psAIMoreRecord to ""
            End
            Send FilelistAfterAI
            Send UpdateSteps
            If (pbAIWindowWatched(Self) = False) Begin
                Set pbEnabled of oAIWatch_tmr to False
            End
        End
        If (pbAIWindowWatched(Self)) Begin
            Get IsProcessRunning of oAIProcess to bRunning
            If (bRunning = False) Begin
                Send CleanUp of oAIProcess
                Set pbAIWindowWatched to False
                Set pbEnabled of oAIWatch_tmr to False
                Set pbAIWorking to False
                Send SetNextText (psNextShown(Self))
                If (psAIStarted(Self) <> "" and psAIFinished(Self) = "") Begin
                    Set psAIFinished to (sTool + "'s window was closed, without saying it had finished.")
                    Send AIGivenEnded
                    Send FilelistAfterAI
                    Send UpdateSteps
                End
            End
        End
        // The line about the AI tool that still works, pushed again when its minutes change
        If (pbAIWorking(Self) and AIWorkingMinutes(Self) <> piAIWorkingMinutesShown(Self)) Begin
            Send SetNextText (psNextShown(Self))
        End
    End_Procedure

    // Whether step sStep (its button's caption, "4. Run tests") may start: True at once when no AI tool that step 3
    // started still works (pbAIWorking); otherwise the user is asked (2026-12-26) - many AI tools run while a test set
    // is built, and one still working in its window was easy to miss. When the builder cannot see the tool's window,
    // only the tool saying it has finished would end the question: the answer Yes ends it then.
    Function AIWorkingAllows String sStep Returns Boolean
        Integer iAnswer
        Boolean bWatched

        If (pbAIWorking(Self) = False) Begin
            Function_Return True
        End
        Get pbAIWindowWatched to bWatched
        Get FTYesNoBox (AIStillWorkingQuestion(oBuilder, psAIToolStarted(Self), sStep, AIWorkingSeconds(Self), bWatched)) ;
            (psAIToolStarted(Self) + " is still working") MB_DEFBUTTON2 to iAnswer
        If (iAnswer <> MBR_Yes) Begin
            Function_Return False
        End
        If (bWatched = False) Begin
            Set pbAIWorking to False
            Send SetNextText (psNextShown(Self))
        End
        Function_Return True
    End_Function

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
    // leave the list.
    Procedure RunTests
        tBuilderResult Analysis
        tBuilderTestFailure[] aFailures
        tBuilderSavedFile[] aSaved
        String[] asLog asResults asWaiting asGroups asAlso asFixtures asMoveErrors asExtra asTry asFailed asNotRun asWaitingNames
        tBuilderLeftStub[] aLeftNow
        String sSws sProgram sResults sExe sRoot sStubs sMoved sTried sKept
        Integer iTests iKnown iTestsBefore iPromoted iAdded iGroup iGroupTests iGroupStubs iGroupFailed iGroupBugs iItem iTried iWaitingStubs iWaitingLeft iLeftItem
        Boolean bOk bKept bRestored

        Get psShown of (oWorkspace_fm(oWorkspaceHost(Self))) to sSws
        If ((Trim(sSws) <> psAnalyzed(Self)) or (psAnalyzed(Self) = "")) Begin
            If (AnalyzeWorkspace(Self) = False) Begin
                Procedure_Return
            End
        End
        Get pResult to Analysis
        If (Analysis.WS.sError <> "") Begin
            Procedure_Return
        End
        // what an AI tool did shows from this run on - also when it ends before the analysis, on a compile error
        Set psAIStarted to ""
        Set psAIFinished to ""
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
            Get RootFixtureFile of oBuilder Analysis sProgram to sRoot
            If (sRoot <> "") Begin
                Get PromoteFilledStubs of oBuilder Analysis sRoot (&asLog) to iPromoted
                If (iPromoted > 0) Begin
                    Get AddKeptUsesToRoot of oBuilder sRoot (KeptTestsFolder(oBuilder, Analysis.WS.sHome)) sProgram (&asLog) to iAdded
                End
                // A test file with no Use line yet - its code under test is not in the test program - is tried with one:
                // the Use line stays when the test program compiles with it, else it goes again (below)
                Move (vFolderFormat(KeptTestsFolder(oBuilder, Analysis.WS.sHome))) to sKept
                Get KeptFilesToTry of oBuilder sRoot sKept sProgram (pasUseTriedFailed(oBuilder)) to asTry
                Get TryKeptUses of oBuilder sRoot asTry (&asLog) to iTried
            End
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
        Get BuildTestProgram of oBuilder Analysis sProgram (&asLog) to bOk
        Set psCompileMoved of oBuilder to ""
        Set psCompileTried of oBuilder to ""
        // The filled-in stubs moved up stop it compiling - one compiled in its place thanks to a Use of a test file
        // before it, and the test file it went into is Used earlier - or the Use lines tried do: all put back, and
        // compiled again without them
        Get paSavedFiles of oBuilder to aSaved
        If (pbRunStopped(oBuilder)) Begin
            // Stopped during the compile: nobody knows yet whether it compiles with the moved stubs and the Use lines
            // tried, so the files go back as they were, and the next run moves and tries them again
            If ((iPromoted > 0 or iTried > 0) and SizeOfArray(aSaved) > 0) Begin
                Get RestoreSavedFiles of oBuilder to bRestored
                If (bRestored) Begin
                    Move "The changes to test files listed above are undone. The next '4. Run tests' makes them again." to asLog[SizeOfArray(asLog)]
                End
                Else Begin
                    Move "    ! The changes to test files listed above could not all be undone. Look at the files named above." to asLog[SizeOfArray(asLog)]
                End
            End
        End
        Else If (bOk = False and (iPromoted > 0 or iTried > 0) and SizeOfArray(aSaved) > 0) Begin
            Get pasCompileErrors of oBuilder to asMoveErrors
            Get NewStubsFolder of oBuilder Analysis.WS.sHome to sStubs
            Move "" to sMoved
            For iItem from 0 to (SizeOfArray(aSaved) - 1)
                If (aSaved[iItem].bExisted and Lowercase(Left(aSaved[iItem].sPath, Length(sStubs))) = Lowercase(sStubs)) Begin
                    Move (sMoved + If((sMoved = ""), "", ", ") + Mid(aSaved[iItem].sPath, Length(aSaved[iItem].sPath), (Length(sStubs) + 1))) to sMoved
                End
            Loop
            Move (StrJoinFromArray(asTry, ", ")) to sTried
            Get RestoreSavedFiles of oBuilder to bRestored
            If (bRestored) Begin
                If (sMoved <> "") Begin
                    Move ("    ! The filled-in stub files listed above, moved from the Stubs folder into DFUnitTests, stopped the test program from compiling, so they are back in " + sStubs + ", and the root fixture as it was: " + sMoved + ;
                        ". Each one probably counts on a Use line of another test file - give it its own: '3. Fix compile errors' asks the AI tool to, and the next '4. Run tests' moves it again.") to asLog[SizeOfArray(asLog)]
                End
                If (iTried > 0) Begin
                    Move ("    ! The test program did not compile with the Use lines tried above, so they are out of " + sRoot + " again: " + sTried + ;
                        ". '3. Fix compile errors' asks the AI tool to fix them; they are tried again once a test file, the root fixture or the test program changed.") to asLog[SizeOfArray(asLog)]
                End
                Send ShowRunStep of oBuilderRunPanel "Run tests" (If((sMoved <> ""), "Compiling the test program again, without the moved stubs (df-cli)...", "Compiling the test program again, without the Use lines tried (df-cli)...")) ""
                Get BuildTestProgram of oBuilder Analysis sProgram (&asLog) to bOk
                If (bOk) Begin
                    Set pasCompileErrors of oBuilder to asMoveErrors
                    Set psCompileMoved of oBuilder to sMoved
                    // it compiles without them: they are not tried again while what they were tried against is as it was
                    If (iTried > 0) Begin
                        Set psCompileTried of oBuilder to sTried
                        Get pasUseTriedFailed of oBuilder to asFailed
                        For iItem from 0 to (SizeOfArray(asTry) - 1)
                            Move (Lowercase(asTry[iItem]) + "|" + UseTrySignature(oBuilder, sRoot, sProgram, (sKept + asTry[iItem]))) to asFailed[SizeOfArray(asFailed)]
                        Loop
                        Set pasUseTriedFailed of oBuilder to asFailed
                    End
                End
            End
            Else If (sMoved <> "") Begin
                Move ("    ! The filled-in stub files listed above, moved from the Stubs folder into DFUnitTests, stopped the test program from compiling, and could not all be put back: " + sMoved + ". Fix the test files the errors name.") to asLog[SizeOfArray(asLog)]
            End
            Else Begin
                Move ("    ! The test program did not compile with the Use lines tried above, and " + sRoot + " could not be put back: take out the Use lines of " + sTried + " by hand.") to asLog[SizeOfArray(asLog)]
            End
        End
        Else If (bOk and iTried > 0) Begin
            Move ("  The test program compiles with the Use lines tried above: they stay in " + sRoot + ".") to asLog[SizeOfArray(asLog)]
        End
        If (bOk) Begin
            Send SaveUserSettingNumber of oBuilderSettings ("BuildSeconds " + sProgram) (piBuildSeconds(oBuilder))
            Send ShowRunStep of oBuilderRunPanel "Run tests" ("Running the tests of " + sExe + "...") ;
                (If((iTestsBefore > 0), (String(iTestsBefore) + " tests at the last run"), ""))
            Get RunTestProgram of oBuilder Analysis sProgram (&asLog) to sResults
            If (sResults <> "") Begin
                Send SaveUserSettingNumber of oBuilderSettings ("TestSeconds " + sProgram) (piTestSeconds(oBuilder))
            End
            If (sResults <> "") Begin
                // Each failure with its file and line, and marked when it is a known bug
                Get LastRunFailures of oBuilder Analysis sProgram (&iTests) to aFailures
                Get ResultLines of oBuilder iTests aFailures Analysis.WS.sHome to asResults
                If (SizeOfArray(asResults) = 0) Begin
                    Move "The test program ran, but has no tests yet." to asLog[SizeOfArray(asLog)]
                End
                // These lines go with the counts, above the known bugs - their list ends the results (LinesBeforeKnownBugs)
                Move (ResizeArray(asExtra, 0)) to asExtra
                // A test group a normal run leaves out (pbTestGroupOnRequest), not chosen in 'Tests to run': its tests are in
                // none of the numbers above. Named, with where to choose it (2026-12-23: "only when asked for" said neither).
                Get pasOnRequestGroups to asGroups
                If (SizeOfArray(asResults) > 0 and SizeOfArray(asGroups) > 0 and SizeOfArray(pasAlsoRunGroups(oBuilder)) < SizeOfArray(asGroups)) Begin
                    Get pasAlsoRunGroups of oBuilder to asAlso
                    Move (ResizeArray(asNotRun, 0)) to asNotRun
                    For iItem from 0 to (SizeOfArray(asGroups) - 1)
                        If (SearchArray(asGroups[iItem], asAlso) = -1) Begin
                            Move asGroups[iItem] to asNotRun[SizeOfArray(asNotRun)]
                        End
                    Loop
                    Move ("    + Not run: the tests of " + If((SizeOfArray(asNotRun) = 1), "test group ", "test groups ") + StrJoinFromArray(asNotRun, ", ") + ;
                        ". A normal test run leaves " + If((SizeOfArray(asNotRun) = 1), "that group", "those groups") + " out: choose " + If((SizeOfArray(asNotRun) = 1), "it", "one") + ;
                        " in the 'Tests to run' box to run its tests too.") to asExtra[SizeOfArray(asExtra)]
                End
                // ...and the ones that ran, as the box under '4. Run tests' asked: how many of the tests above are theirs - none means the
                // group did not run (an older test program, say)
                If (SizeOfArray(asResults) > 0) Begin
                    Get pasAlsoRunGroups of oBuilder to asAlso
                    For iGroup from 0 to (SizeOfArray(asAlso) - 1)
                        Get GroupFixtureNames of oBuilder Analysis sProgram asAlso[iGroup] to asFixtures
                        Get TestCountOfFixtures of oBuilder (rfReadEncodedFileAsString(sResults)) asFixtures to iGroupTests
                        Move 0 to iGroupStubs
                        Move 0 to iGroupFailed
                        Move 0 to iGroupBugs
                        For iItem from 0 to (SizeOfArray(aFailures) - 1)
                            If (SearchArray(FixtureOfPath(oBuilder, aFailures[iItem].sFixture), asFixtures) <> -1) Begin
                                If (aFailures[iItem].bStub) Begin
                                    Increment iGroupStubs
                                End
                                Else If (aFailures[iItem].sBug <> "") Begin
                                    Increment iGroupBugs
                                End
                                Else If (aFailures[iItem].bSkipped = False) Begin
                                    Increment iGroupFailed
                                End
                            End
                        Loop
                        If (iGroupTests = 0) Begin
                            Move ("    ! Also run: test group " + asAlso[iGroup] + " - but none of its tests ran. Check the group's name in the 'Also run' box (as its fixture's psTestGroup says it), and that the test program is compiled with DFUnit 0.1.5 or later.") to asExtra[SizeOfArray(asExtra)]
                        End
                        Else Begin
                            Move ("    + Also run: test group " + asAlso[iGroup] + " - " + String(iGroupTests) + If((iGroupTests = 1), " test", " tests") + ;
                                If((iGroupStubs > 0), (", " + String(iGroupStubs) + " of them stubs not filled in yet"), "") + ;
                                If((iGroupFailed > 0), (", " + String(iGroupFailed) + " failed"), "") + ;
                                If((iGroupBugs > 0), (", " + String(iGroupBugs) + If((iGroupBugs = 1), " bug found", " bugs found")), "") + ".") to asExtra[SizeOfArray(asExtra)]
                        End
                    Loop
                End
                // Stubs Write test stubs wrote are not run until they are copied in: a clean run says nothing of them
                If (bKept = False) Begin
                    Get WaitingStubFiles of oBuilder Analysis.WS.sHome Analysis.asFiles to asWaiting
                End
                If (SizeOfArray(asWaiting) > 0) Begin
                    Move ("    ! " + String(SizeOfArray(asWaiting)) + If((SizeOfArray(asWaiting) = 1), " stub file", " stub files") + " in " + NewStubsFolder(oBuilder, Analysis.WS.sHome) + ;
                        If((SizeOfArray(asWaiting) = 1), " is", " are") + " not in the test program, so " + If((SizeOfArray(asWaiting) = 1), "it", "they") + " did not run. Copy those you want into " + ;
                        Left(sProgram, RightPos("\", sProgram)) + " and Use each in " + CS_BuilderTestRoot + ".") to asExtra[SizeOfArray(asExtra)]
                End
                // ...and where the tests are kept: a stub file gets its Use line once it is filled in, so the stubs of the
                // files that have none yet are in no number above - but '3. Fill in stubs' counts them (2026-12-23)
                If (bKept and sRoot <> "") Begin
                    Get PendingStubFilesNotUsed of oBuilder (NewStubsFolder(oBuilder, Analysis.WS.sHome)) sRoot to asWaiting
                    If (SizeOfArray(asWaiting) > 0) Begin
                        Move (PendingStubNames(oBuilder, asWaiting)) to asWaitingNames
                        Move (SizeOfArray(asWaitingNames)) to iWaitingStubs
                        // Those of them the AI tool left: '3. Fill in stubs' does not offer them, 'Stubs left...' does
                        Get paLeftStubs to aLeftNow
                        Move 0 to iWaitingLeft
                        For iLeftItem from 0 to (SizeOfArray(aLeftNow) - 1)
                            If (SearchArray(aLeftNow[iLeftItem].sName, asWaitingNames) >= 0) Begin
                                Increment iWaitingLeft
                            End
                        Loop
                        // 2026-12-25: the text said "each gets its Use line, and its stubs run" - not plain words
                        Move ("    + " + String(iWaitingStubs) + If((iWaitingStubs = 1), " more stub is", " more stubs are") + " not filled in yet, in " + String(SizeOfArray(asWaiting)) + ;
                            If((SizeOfArray(asWaiting) = 1), " stub file", " stub files") + ". " + If((iWaitingStubs = 1), "Its test does", "Their tests do") + ;
                            " not run yet: the builder adds a stub file to the test program once its stubs are filled in (step 3).") to asExtra[SizeOfArray(asExtra)]
                        If (iWaitingLeft > 0) Begin
                            Move ("      " + If((iWaitingLeft = iWaitingStubs), If((iWaitingStubs = 1), "The AI tool left it", "The AI tool left all of them"), ("The AI tool left " + String(iWaitingLeft) + " of them")) + ;
                                ": click 'Stubs left...' to decide what to do with " + If((iWaitingLeft = 1), "it.", "each one.")) to asExtra[SizeOfArray(asExtra)]
                        End
                    End
                End
                Get LinesBeforeKnownBugs of oBuilder asResults asExtra to asResults
            End
        End
        Set phoRunPanel of oBuilder to 0
        Send AllowStop of oBuilderRunPanel False
        Send Cursor_Ready of Cursor_Control

        // For the Next line
        If (pbRunStopped(oBuilder)) Begin
            // as before a first run: 'click 4. Run tests'
            Set piLastFailed to -1
        End
        Else If (sResults = "") Begin
            Set piLastFailed to -2
        End
        Else If (SizeOfArray(asResults) = 0) Begin
            Set piLastFailed to -1
        End
        Else Begin
            // Only those to check: a known bug fails on purpose, and so does a stub not filled in yet
            Get KnownBugCount of oBuilder aFailures to iKnown
            Set piLastFailed to (ToCheckCount(oBuilder, aFailures))
            Set piKnownBugs to iKnown
            Set paFoundBugs to (FoundBugs(oBuilder, aFailures))
        End
        Move (AppendArray(asResults, asLog)) to asResults
        Move (InsertInArray(asResults, 0, ("---- Run tests, " + String(CurrentDateTime()) + " - " + sProgram))) to asResults
        Set pasTestResults to asResults
        // Stopped by the user: the panel closes at once. The workspace is analyzed again only when test files changed.
        If (pbRunStopped(oBuilder) and iPromoted = 0 and iAdded = 0 and iTried = 0) Begin
            Send UpdateSteps
            Send ShowReport
            Send Stop_StatusPanel of oBuilderRunPanel
            Procedure_Return
        End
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

    // sFile's name without its folder. Pure.
    Function FileNameOf String sFile Returns String
        Function_Return (Mid(sFile, Length(sFile), (RightPos("\", sFile) + 1)))
    End_Function

    // The workspace file with the test program (psTestWorkspace) opened in place of this one, after a Yes, and analyzed.
    // False: step 2 goes on with this file, to '2. Set up test program', which asks first.
    Function OpenTestWorkspace Returns Boolean
        String sTests sCRLF sThis
        Integer iAnswer
        Boolean bOk
        Move (Character(13) + Character(10)) to sCRLF
        Get psTestWorkspace to sTests
        Move (FileNameOf(Self, psAnalyzed(Self))) to sThis
        Get FTYesNoBox (sThis + " has no test program, but another workspace file in the same folder has one: " + FileNameOf(Self, sTests) + "." + sCRLF + sCRLF + ;
            "Open " + FileNameOf(Self, sTests) + " in the builder now?" + sCRLF + sCRLF + ;
            "Yes: the builder opens that file and analyzes it." + sCRLF + sCRLF + ;
            If(pbCanSetUp(Self), ("No: the builder asks whether to set up a test program for " + sThis + " too."), "No: nothing is changed.")) "Open test workspace" MB_DEFBUTTON1 to iAnswer
        If (iAnswer <> MBR_Yes) Begin
            Function_Return (pbCanSetUp(Self) = False)
        End
        Send ShowValue of (oWorkspace_fm(oWorkspaceHost(Self))) sTests
        Get AnalyzeWorkspace to bOk
        Function_Return True
    End_Function

    // Step 2: a workspace without a test program gets one (Set up test program); one that has it gets stubs for its
    // next riskiest methods (Write test stubs). One whose tests are in another workspace file of the same folder:
    // that file is opened (OpenTestWorkspace). Which one, the analysis tells - made first when there is none.
    Procedure Step2
        String sSws
        Get psShown of (oWorkspace_fm(oWorkspaceHost(Self))) to sSws
        If ((Trim(sSws) <> psAnalyzed(Self)) or (psAnalyzed(Self) = "")) Begin
            If (AnalyzeWorkspace(Self) = False) Begin
                Procedure_Return
            End
        End
        If (pbHasTestProgram(Self) = False and psTestWorkspace(Self) <> "") Begin
            If (OpenTestWorkspace(Self)) Begin
                Send UpdateSteps
                Procedure_Return
            End
        End
        If (pbHasTestProgram(Self) or pbCanSetUp(Self) = False) Begin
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
        Set pbNoStubKnown to False
        Set pasNoStub to asNone
        Get pResult to Analysis
        If (psAnalyzed(Self) = "" or Analysis.WS.sError <> "" or pbHasTestProgram(Self) = False) Begin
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
        Set pasNoStub to (NoStubNames(oBuilder, Analysis, StubFolder(oBuilder, Analysis.WS.sHome)))
        Set psKeptTestsFolder of oBuilder to ""
        Set pbNoStubKnown to True
    End_Procedure

    // How many stubs '2. Write test stubs' would write for the choice of the iTop riskiest methods; -1 when that is
    // not known (pbNoStubKnown).
    Function NewStubsFor Integer iTop Returns Integer
        tBuilderResult Analysis
        If (pbNoStubKnown(Self) = False) Begin
            Function_Return -1
        End
        Get pResult to Analysis
        Function_Return (NewStubCountIn(oBuilder, Analysis, iTop, pasNoStub(Self)))
    End_Function

    // How many stubs '2. Write test stubs' would write now, for the choice under it (piNewStubs; -1 = not known).
    Procedure RefreshNewStubs
        Set piNewStubs to (NewStubsFor(Self, TopWanted(Self)))
    End_Procedure

    // True when '2. Write test stubs' has something new to write - never before an analysis: 1. Analyze comes first.
    // After one: for a workspace without a test program (it sets one up), or when the choice under it has a method that gets a stub
    // (piNewStubs) - and, when the stubs go to the folder replaced at each run, a larger choice than the one written
    // since the last analysis: the same choice writes the same stubs again.
    Function Step2HasWork Returns Boolean
        tBuilderResult Analysis
        Get pResult to Analysis
        If (psAnalyzed(Self) = "" or Analysis.WS.sError <> "") Begin
            Function_Return False
        End
        If (pbHasTestProgram(Self) = False) Begin
            Function_Return True
        End
        // the tests have not run yet: the Next line says '4. Run tests' first, and stubs written now could be for
        // methods the tests already call (2026-12-19: a workspace new to the builder had both 2 and 4 to click)
        If (piLastFailed(Self) = -1 and piPendingStubs(Self) = 0 and HasCompileErrors(Self) = False and psAIStarted(Self) = "") Begin
            Function_Return False
        End
        If (piNewStubs(Self) = 0) Begin
            Function_Return False
        End
        If (psStubsWritten(Self) <> "" and TopCount(oBuilder, Analysis, TopWanted(Self)) <= piWrittenTop(Self)) Begin
            Function_Return False
        End
        Function_Return True
    End_Function

    // True when '3. Fill in stubs' has work after an analysis: a test to check (piLastFailed), tests to add
    // (IsMoreTestsStep), stubs with a TODO the AI tool has not left (FreshPendingStubs; -1 = just set up), or stubs
    // written that wait to be copied in.
    Function Step3HasWork Returns Boolean
        tBuilderResult Analysis
        Get pResult to Analysis
        If (psAnalyzed(Self) = "" or Analysis.WS.sError <> "") Begin
            Function_Return False
        End
        Function_Return (HasCompileErrors(Self) or piLastFailed(Self) > 0 or IsFixBugsStep(Self) or IsMoreTestsStep(Self) or FreshPendingStubs(Self) <> 0 or psStubsWritten(Self) <> "" or piWaitingStubs(Self) > 0)
    End_Function

    // Whether the choice under '2.' (oTop_cf) matters now: after an analysis that found methods worth a test, unless
    // not even All writes a new stub (pbTopWritesNone) - then step 3 adds more tests instead. Not the same as step 2
    // having work (Step2HasWork): when the choice made writes no new stub but a larger one would, step 2 is greyed
    // out and the Next line says to choose more (Step2Advice), so the choice must stay open.
    Function TopChoiceMatters Returns Boolean
        tBuilderResult Analysis
        If (psAnalyzed(Self) = "" or pbTopWritesNone(Self)) Begin
            Function_Return False
        End
        Get pResult to Analysis
        Function_Return (Analysis.WS.sError = "" and SizeOfArray(Analysis.aRisk) > 0)
    End_Function

    // Whether the choice under '4.' (oAlsoRun_cf) matters now: step 4 can run (a test program), and the test program
    // has test groups that run only when asked for (pasOnRequestGroups, RefreshAlsoRun).
    Function AlsoRunMatters Returns Boolean
        Function_Return (pbHasTestProgram(Self) and SizeOfArray(pasOnRequestGroups(Self)) > 0)
    End_Function

    // What the Next line says of step 2 once the tests pass: click it, or - when it has nothing new to write for the
    // choice under it, and a larger choice would - choose more; "" when every method worth a test has a test or a stub.
    // The choice is a number of NEW stubs (TopForWanted) since 2026-12-25: until then it was the riskiest N, so once
    // those all had a stub each round wrote only the one or two methods that had moved into them.
    Function Step2Advice Returns String
        tBuilderResult Analysis
        Integer iTop iNew
        Get pResult to Analysis
        If (SizeOfArray(Analysis.aRisk) = 0) Begin
            Function_Return ""
        End
        Get TopCount of oBuilder Analysis (TopWanted(Self)) to iTop
        If (Step2HasWork(Self)) Begin
            Get piNewStubs to iNew
            If (iNew > 0) Begin
                Function_Return ("Click 2. Write " + String(iNew) + If((iNew = 1), " test stub - for the riskiest method that has", (" test stubs - for the " + String(iNew) + " riskiest methods that have")) + " neither a test nor a stub yet.")
            End
            Function_Return "Click 2. Write test stubs - for the riskiest methods that no test calls yet."
        End
        // ...but only when a larger choice writes one: when not even All does (pbTopWritesNone), the Next line says why
        // instead (DeletedStubsText) - 2026-12-18 it said to choose more when every stub had been deleted
        If (iTop < SizeOfArray(Analysis.aRisk) and pbTopWritesNone(Self) = False) Begin
            Function_Return ("The stubs for this choice are written already. To write more, choose a larger number in the 'New test stubs each time' box.")
        End
        Function_Return ""
    End_Function

    // What to do now, for the Next line: from the last analysis, Set up, Write test stubs and Run tests.
    Function NextStep Returns String
        tBuilderResult Analysis
        String sDone sMoreDone sMore sLeft
        Integer iPending iFailed iLeft

        Get pResult to Analysis
        Get FreshPendingStubs to iPending
        Move (SizeOfArray(paLeftStubs(Self))) to iLeft
        Get piLastFailed to iFailed
        If (psAnalyzed(Self) = "" and pbHasTestProgram(Self) = False) Begin
            Function_Return "choose the workspace's .sws file, and click 1. Analyze."
        End
        If (psAnalyzed(Self) <> "" and Analysis.WS.sError <> "") Begin
            Function_Return "choose a workspace that can be read - the report says what went wrong."
        End
        // Step 3's AI tool has said it is done, or its window was closed
        If (psAIStarted(Self) <> "" and psAIFinished(Self) <> "") Begin
            If (pbHasTestProgram(Self)) Begin
                Function_Return (psAIFinished(Self) + " Click 4. Run tests: it compiles the test program, runs the tests and analyzes again - then this line says what is next.")
            End
            Function_Return (psAIFinished(Self) + " Click 1. Analyze - then this line says what is next.")
        End
        // Step 3 started an AI tool: what it changed shows only once the tests run again
        If (psAIStarted(Self) <> "") Begin
            If (pbHasTestProgram(Self)) Begin
                Function_Return (psAIStarted(Self) + " When it has finished, click 4. Run tests: it compiles the test program, runs the tests and analyzes again - then this line says what is next.")
            End
            Function_Return (psAIStarted(Self) + " When it has finished, click 1. Analyze - then this line says what is next.")
        End
        // the tests are in another workspace file of the same folder
        If (pbHasTestProgram(Self) = False and psTestWorkspace(Self) <> "") Begin
            Function_Return ("click 2. Open test workspace. This workspace file has no test program, but " + FileNameOf(Self, psTestWorkspace(Self)) + " in the same folder has one: the builder opens that file and analyzes it.")
        End
        // a workspace of an earlier release than DataFlex 26: stubs, but no test program set up from here
        If (pbHasTestProgram(Self) = False and pbCanSetUp(Self) = False) Begin
            If (psStubsWritten(Self) <> "") Begin
                Function_Return "click 3. Fill in stubs to have an AI tool fill in the test stubs, or fill them in by hand. They are in the Stubs folder in 'Files go to'. To run them, the workspace needs DFUnit's test program. The builder cannot set one up for this DataFlex release, so add it by hand with SetupUnitTests.bat from DFUnit."
            End
            Function_Return "click 2. Write test stubs. The workspace has no unit tests yet, and the builder cannot set up a test program for this DataFlex release. It writes a test stub for each of the riskiest methods."
        End
        If (pbHasTestProgram(Self) = False) Begin
            Function_Return "click 2. Set up test program - the workspace has no unit tests yet. It writes a test program, with a stub for each of the riskiest methods."
        End
        If (psStubsWritten(Self) <> "") Begin
            Function_Return "copy the stubs you want from the Stubs folder in 'Files go to' into the test program's folder, and Use each file in its root fixture. Then 3. Fill in."
        End
        If (HasCompileErrors(Self)) Begin
            If (psCompileMoved(oBuilder) <> "") Begin
                Function_Return ("the filled-in stubs moved from the Stubs folder into DFUnitTests stopped the test program from compiling, so they are back in the Stubs folder - click 3. Fix compile errors: " + AIToolShown(Self) + " gives them the Use lines they need. Then 4. Run tests.")
            End
            If (psCompileTried(oBuilder) <> "") Begin
                Function_Return ("test files stopped the test program compiling once Used, so their Use lines are out again - click 3. Fix compile errors: " + AIToolShown(Self) + " fixes them. Then 4. Run tests tries them again.")
            End
            Function_Return ("the test program does not compile - click 3. Fix compile errors: " + AIToolShown(Self) + " fixes the test files the errors name. Or fix them by hand - the report says where. Then 4. Run tests.")
        End
        If (iFailed > 0) Begin
            Function_Return (String(iFailed) + If((iFailed = 1), " test fails", " tests fail") + " - click 3. Check failing tests: " + AIToolShown(Self) + " fixes a test that is wrong, and marks one that shows a bug in the code. Or open the test - the report says where it is.")
        End
        // How the tests went, in one sentence - with the known bugs in it: no step here helps with them, the code under
        // test needs fixing. "Every other test passes", with the bugs a sentence later, read as nonsense (2026-12-13).
        If (piKnownBugs(Self) > 0) Begin
            Move ("All tests passed, except " + If((piKnownBugs(Self) = 1), "the one", ("the " + String(piKnownBugs(Self)))) + ;
                " that found a bug in the code under test (" + If((piKnownBugs(Self) = 1), "it is listed in the 'Output Info:', and why it fails", "they are listed in the 'Output Info:', and why they fail") + ") - " + ;
                If((piKnownBugs(Self) = 1), "it fails", "they fail") + " until the code is fixed.") to sDone
        End
        Else Begin
            Move "All tests passed." to sDone
        End
        // ...and the stubs no step asks to fill in: the Output Info counts them as failed or skipped, so "All tests
        // passed" alone contradicted it (Nils 2026-12-30)
        If (psOffListStubs(Self) <> "") Begin
            Move (sDone + " " + psOffListStubs(Self)) to sDone
        End
        // A found bug before everything that writes or fills in tests: stubs still with a TODO, and new stubs, come
        // next, and the line says so (2026-12-25: 14 stubs held 6 found bugs back in RDCToolsLib)
        If (IsFixBugsStep(Self)) Begin
            Move "" to sLeft
            If (iPending > 0) Begin
                Move (" Then '3. Fill in stubs' is next: " + String(iPending) + If((iPending = 1), " stub still has", " stubs still have") + " a TODO.") to sLeft
            End
            If (iLeft > 0) Begin
                Move (sLeft + " The AI tool left " + String(iLeft) + If((iLeft = 1), " stub", " stubs") + " - once the bugs are fixed, this line says what to do with " + If((iLeft = 1), "it.", "them.")) to sLeft
            End
            Function_Return (sDone + " Fix the code in the Studio, or click 3. Fix found bugs: " + AIToolShown(Self) + " changes the code under test for " + If((piKnownBugs(Self) = 1), "it", "them") + " - only once you say yes." + sLeft)
        End
        // The stubs the AI tool was given and left (paLeftStubs): another round gives it the same stubs (2026-12-24,
        // RDCToolsLib: 6 rounds in half an hour), so only the user can take them on - in 'Stubs left...'. It goes AFTER
        // the step there is to take - Fill in stubs, Run tests, Write test stubs, Add more tests - and when there is
        // none, it is the step: "click 'Stubs left" lights that button (UpdateNextStepButton).
        Move "" to sLeft
        If (iLeft > 0) Begin
            Move (" The AI tool left " + String(iLeft) + If((iLeft = 1), " stub that needs", " stubs that need") + " a change in the code under test, or no test - click 'Stubs left...' to decide for each one.") to sLeft
        End
        If (iPending = -1) Begin
            Function_Return ("click 3. Fill in stubs: " + AIToolShown(Self) + " fills them in - choose the AI tool under the button. Or fill them in by hand. Then 4. Run tests." + sLeft)
        End
        If (iPending > 0) Begin
            Function_Return ("click 3. Fill in stubs: " + AIToolShown(Self) + " fills them in - " + String(iPending) + If((iPending = 1), " stub still has", " stubs still have") + " a TODO" + If((iLeft > 0), " that the AI tool has not left before", "") + ". Or fill them in by hand. Then 4. Run tests." + sLeft)
        End
        If (iFailed = -1) Begin
            Function_Return ("click 4. Run tests." + sLeft)
        End
        If (iFailed = -2) Begin
            Function_Return ("the tests did not run - the report says why. Fix it, and click 4. Run tests again." + sLeft)
        End
        // One step at a time: new stubs first - a method no test calls at all - then more tests for the tested ones
        If (Step2HasWork(Self)) Begin
            Function_Return (sDone + " " + Step2Advice(Self) + sLeft)
        End
        If (IsMoreTestsStep(Self)) Begin
            // step 2 has nothing to do here (Step2HasWork is False): its button is disabled and its box greyed out, which
            // says so - only a larger choice that would still write stubs is worth a word (2026-12-13)
            // ...and how many methods are left for it: a long list read as a loop that never ends (2026-12-13)
            Move ("3. Add more tests: " + AIToolShown(Self) + " adds tests to existing unit tests, that have few tests and many branches. " + ;
                MoreTestsLeft(oBuilder, SizeOfArray(Analysis.aMoreRounds))) to sMore
            If (pbTopWritesNone(Self) = False and Step2Advice(Self) <> "") Begin
                Function_Return (sDone + " " + Step2Advice(Self) + " Or click " + sMore + sLeft)
            End
            Function_Return (sDone + " Click " + sMore + sLeft)
        End
        If (Step2Advice(Self) <> "") Begin
            Function_Return (sDone + " " + Step2Advice(Self) + sLeft)
        End
        If (sLeft <> "") Begin
            Function_Return (sDone + sLeft)
        End
        // The Need more tests list used up: every method on it has had an Add more tests round. "To give them another",
        // as it said before, left the reader asking: give what, another what (Nils 2026-12-30)
        If (Analysis.iMoreDone > 0) Begin
            Move (" 3. Add more tests has no methods left to add tests for. If you want the AI tool to go through the same methods once more, delete the file " + ;
                MoreRecordFile(oBuilder, Analysis.WS) + " and run 1. Analyze again.") to sMoreDone
        End
        // the methods without a test whose stub was deleted: no step writes them a stub again, so "has a test or a stub"
        // was not true of them (2026-12-18)
        // Analysis.iDeleted of them do not need one: their test stub was deleted (2026-12-18)
        If (Analysis.iDeleted > 0 and Analysis.iDeleted = SizeOfArray(Analysis.aRisk)) Begin
            Function_Return (sDone + " Every method that needs testing has a test, so there is nothing more for the builder to do. " + ;
                DeletedStubsText(oBuilder, Analysis.iDeleted, CS_BuilderStubsRecord) + sMoreDone)
        End
        If (Analysis.iDeleted > 0) Begin
            Function_Return (sDone + " Every method that needs testing has a test or a test stub. " + ;
                DeletedStubsText(oBuilder, Analysis.iDeleted, CS_BuilderStubsRecord) + sMoreDone)
        End
        If (SizeOfArray(Analysis.aRisk) > 0) Begin
            Function_Return (sDone + " Every method that needs testing has a test or a test stub." + sMoreDone)
        End
        Function_Return (sDone + " Every method that needs testing has a test." + sMoreDone)
    End_Function

    // The options under the steps' buttons always show, enabled only while a choice there changes what its step
    // does (their IsEnabled: TopChoiceMatters, Step3HasWork, AlsoRunMatters), so the window does not change shape at
    // the first analysis (2026-12-17). What shows only after one: 'New stubs go:' - for a workspace that has tests -
    // the output folder and its Open button.
    Procedure UpdateOptions
        tBuilderResult Analysis
        Boolean bAnalyzed
        Get pResult to Analysis
        Move (psAnalyzed(Self) <> "" and Analysis.WS.sError = "") to bAnalyzed
        Send ShowRender of (oKeepTests_cf(oViewHost(Self))) (bAnalyzed and pbHasTestProgram(Self))
        Send ShowRender of (oOutput_fm(oViewHost(Self))) bAnalyzed
        Send UpdateRender of (oOpen_btn(oViewHost(Self))) bAnalyzed
    End_Procedure

    // Step 2's label, and the Next line, from what is known now.
    Procedure UpdateSteps
        String sNext
        // Which one is known only after an analysis: until then the step both have. It names how many stubs it writes,
        // when that is known and it has some to write.
        If (pbHasTestProgram(Self) = False and psTestWorkspace(Self) <> "") Begin
            Send UpdateCaption of (oStep2_btn(oViewHost(Self))) "2. Open test workspace..."
        End
        Else If (pbHasTestProgram(Self) = False and pbCanSetUp(Self) and psAnalyzed(Self) <> "") Begin
            Send UpdateCaption of (oStep2_btn(oViewHost(Self))) "2. Set up test program..."
        End
        Else If (piNewStubs(Self) > 0 and Step2HasWork(Self)) Begin
            Send UpdateCaption of (oStep2_btn(oViewHost(Self))) ("2. Write " + String(piNewStubs(Self)) + If((piNewStubs(Self) = 1), " test stub", " test stubs"))
        End
        Else Begin
            Send UpdateCaption of (oStep2_btn(oViewHost(Self))) "2. Write test stubs"
        End
        If (HasCompileErrors(Self)) Begin
            Send UpdateCaption of (oFillIn_btn(oViewHost(Self))) "3. Fix compile errors..."
        End
        Else If (piLastFailed(Self) > 0) Begin
            Send UpdateCaption of (oFillIn_btn(oViewHost(Self))) ("3. Check " + String(piLastFailed(Self)) + If((piLastFailed(Self) = 1), " failing test...", " failing tests..."))
        End
        Else If (IsFixBugsStep(Self)) Begin
            Send UpdateCaption of (oFillIn_btn(oViewHost(Self))) ("3. Fix " + String(piKnownBugs(Self)) + If((piKnownBugs(Self) = 1), " found bug...", " found bugs..."))
        End
        Else If (IsMoreTestsStep(Self)) Begin
            Send UpdateCaption of (oFillIn_btn(oViewHost(Self))) "3. Add more tests..."
        End
        // how many stubs still have a TODO that the AI tool has not left, when known (-1: just set up, not counted yet)
        Else If (FreshPendingStubs(Self) > 0) Begin
            Send UpdateCaption of (oFillIn_btn(oViewHost(Self))) ("3. Fill in " + String(FreshPendingStubs(Self)) + If((FreshPendingStubs(Self) = 1), " stub...", " stubs..."))
        End
        Else Begin
            Send UpdateCaption of (oFillIn_btn(oViewHost(Self))) "3. Fill in stubs..."
        End
        Send UpdateOptions
        // the Instructions caption above it says what it is: the text starts with a capital
        Move (NextStep(Self)) to sNext
        Send SetNextText (" " + Uppercase(Left(sNext, 1)) + Right(sNext, (Length(sNext) - 1)))
        Send UpdateNextStepButton sNext
    End_Procedure

    // The step the Next line names - "click 4. Run tests" - wears the main action's amber (UpdatePrimary); the others
    // do not. "click 'Stubs left" names 'Stubs left...' (5). The first one named wins; none named, none amber.
    Procedure UpdateNextStepButton String sNext
        Handle hoHost
        Integer iStep iPos iBest iBestPos
        Move 0 to iBest
        Move 0 to iBestPos
        For iStep from 1 to 4
            Move (Pos(("lick " + String(iStep) + "."), sNext)) to iPos
            If (iPos > 0 and (iBestPos = 0 or iPos < iBestPos)) Begin
                Move iStep to iBest
                Move iPos to iBestPos
            End
        Loop
        Move (Pos("lick 'Stubs left", sNext)) to iPos
        If (iPos > 0 and (iBestPos = 0 or iPos < iBestPos)) Begin
            Move 5 to iBest
        End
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
        Get pResult to Analysis
        Move (oViewHost(Self)) to hoHost
        Send UpdateEnabled of (oStep2_btn(hoHost))     (Step2HasWork(Self))
        Send UpdateEnabled of (oFillIn_btn(hoHost))    (Step3HasWork(Self))
        Send UpdateEnabled of (oRunTests_btn(hoHost))  (pbHasTestProgram(Self))
        Send UpdateEnabled of (oMethods_btn(hoHost))   (psAnalyzed(Self) <> "" and Analysis.WS.sError = "")
        Send UpdateEnabled of (oFoundBugs_btn(hoHost)) (SizeOfArray(paFoundBugs(Self)) > 0)
        Send UpdateEnabled of (oLeftStubs_btn(hoHost)) (SizeOfArray(paLeftStubs(Self)) > 0)
        Send ShowEnabled   of (oTop_cf(hoHost))        (TopChoiceMatters(Self))
        Send ShowEnabled   of (oFillInTool_cf(hoHost)) (Step3HasWork(Self))
        Send ShowEnabled   of (oAlsoRun_cf(hoHost))    (AlsoRunMatters(Self))
        // The Connections file row always shows: its buttons are enabled when they can do something - Choose once a
        // workspace is analysed, Copy when it has a DFConnId.ini of its own, Test connection once a file is chosen.
        Move (oDatabaseHost(Self)) to hoHost
        Send UpdateEnabled of (oChooseDb_btn(hoHost)) (psAnalyzed(Self) <> "" and Analysis.WS.sError = "")
        Send UpdateEnabled of (oCopyDb_btn(hoHost))   (psAnalyzed(Self) <> "" and Analysis.WS.sError = "" and vFilePathExists(AppConnectionsFile(oBuilder, Analysis.WS)) <> 0)
        Send UpdateEnabled of (oTestDb_btn(hoHost))   (psAnalyzed(Self) <> "" and Analysis.WS.sError = "" and psConnectionsFile(oBuilder) <> "")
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
        String sStyle sWorking sInk
        Set psNextShown to sText
        Get FTColorHex (FTThemeInk()) to sInk
        Move ("padding:6px 8px; font-weight:bold; font-size:11px; user-select:text; color:#" + sInk + ;
            "; background:#" + FTColorHex(BuilderBandColor())) to sStyle
        // An AI tool step 3 started still works: a line of its own above, framed - set apart by the frame, not by colour
        Move "" to sWorking
        If (pbAIWorking(Self)) Begin
            Set piAIWorkingMinutesShown to (AIWorkingMinutes(Self))
            Move ('<div style="padding:5px 8px; margin-bottom:4px; font-weight:bold; font-size:11px; user-select:text; color:#' + sInk + ;
                '; border:2px solid #' + sInk + ';">' + FTHtmlEscape(AIWorkingText(oBuilder, psAIToolStarted(Self), AIWorkingSeconds(Self))) + '</div>') to sWorking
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
            Send ShowValue of hoCombo (psFillInTool(Self))
            Set pbFillingFillIn to False
            Procedure_Return
        End
        Set psFillInTool to CS_BuilderAIToolOther
        Send SaveUserSettingText of oBuilderSettings "FillInTool" CS_BuilderAIToolOther
        Send UpdateSteps
    End_Procedure

    // Step 1: the 1. Analyze button
    Procedure Step1
        Boolean bOk
        Get AnalyzeWorkspace to bOk
    End_Procedure

    // Shown in the report until the first analysis: the four steps.
    Function HowItWorksText Returns String
        String[] asLines
        Move "What it does: it finds the methods in the workspace that most need a unit test, and writes a test stub for each -" to asLines[SizeOfArray(asLines)]
        Move "an empty unit test that calls the method. An AI coding tool (or you) then fills in each stub: the values to pass," to asLines[SizeOfArray(asLines)]
        Move "and the result the method should give. Then the tests run, and show what passes." to asLines[SizeOfArray(asLines)]
        Move "" to asLines[SizeOfArray(asLines)]
        Move "Four steps, left to right - each one's choice shows under its button once it matters:" to asLines[SizeOfArray(asLines)]
        Move "" to asLines[SizeOfArray(asLines)]
        Move "1. Analyze reads the workspace and lists its riskiest methods that no unit test calls yet. Nothing is written." to asLines[SizeOfArray(asLines)]
        Move "" to asLines[SizeOfArray(asLines)]
        Move "2. Write test stubs writes a test stub for each of the riskiest methods - how many, you choose under the button." to asLines[SizeOfArray(asLines)]
        Move "   A workspace without unit tests gets Set up test program here instead, after Analyze: it also writes the DFUnit" to asLines[SizeOfArray(asLines)]
        Move "   test program the stubs run in." to asLines[SizeOfArray(asLines)]
        Move "" to asLines[SizeOfArray(asLines)]
        Move "3. Fill in stubs starts an AI coding tool - Claude Code, Codex, Antigravity or Copilot CLI, or another," to asLines[SizeOfArray(asLines)]
        Move "   chosen under the button - and it fills in the stubs. Or fill them in by hand. A stub fails with a TODO until" to asLines[SizeOfArray(asLines)]
        Move "   it is filled in." to asLines[SizeOfArray(asLines)]
        Move "" to asLines[SizeOfArray(asLines)]
        Move "4. Run tests compiles the test program, runs the tests, shows which pass, and analyzes again: the methods the" to asLines[SizeOfArray(asLines)]
        Move "   tests call drop off the list. When a test fails, step 3 becomes Check failing tests: the AI tool fixes a test" to asLines[SizeOfArray(asLines)]
        Move "   that is wrong, and marks one that shows a bug in the code - listed under Found bugs from then on, and shown with" to asLines[SizeOfArray(asLines)]
        Move "   its test's code in Found bugs... Open in Studio opens the workspace, to step through a failing test." to asLines[SizeOfArray(asLines)]
        Move "   When only found bugs fail, step 3 becomes Fix found bugs: the AI tool changes the code under test for them -" to asLines[SizeOfArray(asLines)]
        Move "   the one step that does, and only after you say yes." to asLines[SizeOfArray(asLines)]
        Move "" to asLines[SizeOfArray(asLines)]
        Move "When every test passes, step 3 becomes Add more tests: for methods with many branches, few tests - a test calls" to asLines[SizeOfArray(asLines)]
        Move "them, but they have more If, Case and loop branches than tests. The AI tool adds tests for the branches - then 4 again." to asLines[SizeOfArray(asLines)]
        Move "" to asLines[SizeOfArray(asLines)]
        Move "The 'Instructions:' line above says what to do now." to asLines[SizeOfArray(asLines)]
        Function_Return (StrJoinFromArray(asLines, (Character(13) + Character(10))))
    End_Function

    // The number a choice under button 2 starts with - "20 new stubs" is 20 - and 0 for All. Pure.
    Function TopChoiceNumber String sChoice Returns Integer
        Move (Trim(sChoice)) to sChoice
        If (Left(sChoice, 3) = "All") Begin
            Function_Return 0
        End
        Function_Return (Integer(Left(sChoice, (Pos(" ", sChoice + " ") - 1))))
    End_Function

    // How many of the riskiest methods a choice under button 2 covers, as TopWanted: for a number, as far down as
    // that many new stubs take (TopForWanted); for All, every method worth a test.
    Function TopWantedOf String sChoice Returns Integer
        tBuilderResult Analysis
        If (Left(Trim(sChoice), 3) = "All") Begin
            Get pResult to Analysis
            Function_Return (SizeOfArray(Analysis.aRisk))
        End
        Function_Return (TopForWanted(Self, TopChoiceNumber(Self, sChoice)))
    End_Function

    // The choices under button 2 made again from the last analysis: only the numbers below the methods worth a
    // test it found, then "All N methods worth a test" - a workspace with 17 gets that one choice, as 20 or 100
    // would give the same 17. The workspace's saved choice (CS_BuilderTopSetting: the number, -1 = All) is shown
    // again; without one, the choice made stays when it is still there. A number no longer offered is All.
    Procedure RefreshTopChoices
        String sOld sChoice
        Integer iItem iCount iSaved iOld iPick

        Get psShown of (oTop_cf(oViewHost(Self))) to sOld
        Get TopChoiceNumber sOld to iOld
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
        Set pbTopWritesNone to (pbHasTestProgram(Self) and pbNoStubKnown(Self) and iCount > 0 and NewStubsFor(Self, TopWantedOf(Self, sChoice)) = 0)
        // No choice saved: the smallest that writes a stub - not 20 riskiest that all have one
        If (iSaved = 0 and pbNoStubKnown(Self) and pbPickTop(Self)) Begin
            Move -1 to iPick
            For iItem from 0 to (iCount - 1)
                If (iPick = -1 and NewStubsFor(Self, TopWantedOf(Self, Combo_Value((oTop_cf(oViewHost(Self))), iItem))) > 0) Begin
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
                If (TopChoiceNumber(Self, Combo_Value((oTop_cf(oViewHost(Self))), iItem)) = iOld) Begin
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

        Object oWorkspace_fm is a cBuilderWebForm
            Set piColumnIndex to 0
            Set piColumnSpan to 61
            Set piRowIndex to 0
            Set psLabel to "Workspace:"
            Set piLabelOffset to 104
            Set psToolTip to "The .sws file of the workspace to analyze"

            // Another workspace: the last one's analysis no longer applies - the window goes back to how it starts
            Procedure OnValueChanged
                String sValue
                Get psShown to sValue
                If (psAnalyzed(oTestBuilder) <> "" and Lowercase(Trim(sValue)) <> Lowercase(psAnalyzed(oTestBuilder))) Begin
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
                    Send ShowValue of oWorkspace_fm sFile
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
                Send ShowBuilderMethods (oBuilder(oTestBuilder)) (pResult(oTestBuilder)) (TopWanted(oTestBuilder))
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

            // Before an analysis: the usual choices. After one (RefreshTopChoices): only the numbers below the new
            // stubs there are to write (NewStubsFor All; the methods worth a test while that is not known), and All
            // with that number.
            Procedure Combo_Fill_List
                tBuilderResult Analysis
                Integer iCount iLeft
                If (psAnalyzed(oTestBuilder) = "") Begin
                    Send Combo_Add_Item "20 new stubs"
                    Send Combo_Add_Item "50 new stubs"
                    Send Combo_Add_Item "100 new stubs"
                    Send Combo_Add_Item "All methods left"
                    Procedure_Return
                End
                Get pResult of oTestBuilder to Analysis
                Move (SizeOfArray(Analysis.aRisk)) to iCount
                Get NewStubsFor of oTestBuilder iCount to iLeft
                If (iLeft < 0) Begin
                    Move iCount to iLeft
                End
                If (iLeft > 20) Begin
                    Send Combo_Add_Item "20 new stubs"
                End
                If (iLeft > 50) Begin
                    Send Combo_Add_Item "50 new stubs"
                End
                If (iLeft > 100) Begin
                    Send Combo_Add_Item "100 new stubs"
                End
                If (iLeft = 0) Begin
                    Send Combo_Add_Item "All - no method left"
                End
                Else Begin
                    Send Combo_Add_Item ("All " + String(iLeft) + If((iLeft = 1), " new stub", " new stubs"))
                End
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
                If (psAnalyzed(oTestBuilder) = "" or pbFillingTop(oTestBuilder)) Begin
                    Procedure_Return
                End
                Get psShown to sValue
                If (Trim(sValue) <> "") Begin
                    Send SaveWorkspaceNumber of oTestBuilder CS_BuilderTopSetting (If((Left(Trim(sValue), 3) = "All"), -1, Integer(Left(Trim(sValue), (Pos(" ", Trim(sValue) + " ") - 1)))))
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
                Set psFillInTool of oTestBuilder to sSaved
                Set psFillInCommand of oTestBuilder to (UserSettingText(oBuilderSettings, "FillInCommand", ""))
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
                Set psFillInTool of oTestBuilder to sValue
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

            // Nothing to choose - analysed, but no test program, or no group in it - and the one item says why the box
            // is greyed out (2026-12-17: "Usual tests only", greyed out, left the user guessing how to enable it).
            // Before an analysis, the usual choice.
            Procedure Combo_Fill_List
                String[] asGroups
                Integer iItem
                Get pasOnRequestGroups of oTestBuilder to asGroups
                If (psAnalyzed(oTestBuilder) <> "" and (pbHasTestProgram(oTestBuilder) = False or SizeOfArray(asGroups) = 0)) Begin
                    If (pbHasTestProgram(oTestBuilder)) Begin
                        Send Combo_Add_Item CS_BuilderAlsoRunNoGroup
                    End
                    Else Begin
                        Send Combo_Add_Item CS_BuilderAlsoRunNoProgram
                    End
                    Procedure_Return
                End
                Send Combo_Add_Item CS_BuilderAlsoRunNothing
                For iItem from 0 to (SizeOfArray(asGroups) - 1)
                    Send Combo_Add_Item (CS_BuilderAlsoRunGroup + asGroups[iItem])
                Loop
                If (SizeOfArray(asGroups) > 1) Begin
                    Send Combo_Add_Item CS_BuilderAlsoRunAll
                End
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
                Set pasAlsoRunGroups of oBuilder to (AlsoRunGroups(oTestBuilder, sValue))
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
                Get pResult of oTestBuilder to Analysis
                Send ShowFoundBugs (oBuilder(oTestBuilder)) (paFoundBugs(oTestBuilder)) Analysis.WS.sHome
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
        Send ShowValue of (oWorkspace_fm(oWorkspaceHost(Self))) sSws
        Send SetReportText (HowItWorksText(Self))
        // Before the first analysis only the workspace and the four steps show
        Send UpdateOptions
        // The view's ground is the FlexTron ground its host paints (FTWebBg), in both themes, as a FlexTron dialog's is
        // (cFTModalPanel): no native grey shows at its edges
        Set Color     to (FTWebBg())
        Set TextColor to (FTThemeInk())
        Send SetNextText " Choose the workspace's .sws file, and click '1. Analyze'."
    End_Procedure

End_Object

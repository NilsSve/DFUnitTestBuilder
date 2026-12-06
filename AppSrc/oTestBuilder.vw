// oTestBuilder.vw - DFUnitTestBuilder's one page: pick a workspace, Analyze it, read the report, and write test stubs
// for its riskiest methods.
//
// Analyze reads the workspace and shows the report below; nothing is written. Write test stubs writes the report
// and the stubs into the workspace's DFUnitTestBuilder folder - the last run's files there go to the Recycle Bin
// first - and changes no source file; the folder shows under the buttons, and Open shows it in Explorer. The combo says how many of the
// riskiest methods are named first in the report and get a stub. Set up test program gives a workspace without a
// DFUnit test program one, ready to build, after a Yes: it changes the workspace file. The last workspace is
// remembered.
Use cRDCView.pkg
Use cRDCForm.pkg
Use cRDCButton.pkg
Use cRDCComboForm.pkg
Use cTextEdit.pkg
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
    Set Icon to "UnitTesting.ico"

    // The last analysis, and the .sws it was made of ("" = none yet)
    Property tBuilderResult pResult
    Property String psAnalyzed ""

    Object oBuilder is a cTestBuilder
    End_Object

    // ---- The steps ------------------------------------------------------------------------------------------------

    // How many methods the combo asks for: a number, or all the methods worth a test.
    Function TopWanted Returns Integer
        tBuilderResult R
        String sValue
        Get Value of oTop_cf to sValue
        If (Left(Trim(sValue), 3) = "All") Begin
            Get pResult to R
            Function_Return (SizeOfArray(R.aRisk))
        End
        Function_Return (Integer(Left(Trim(sValue), (Pos(" ", Trim(sValue) + " ") - 1))))
    End_Function

    Procedure ShowReport
        tBuilderResult R
        String[] asLines
        Get pResult to R
        Get ReportLines of oBuilder R (TopWanted(Self)) to asLines
        Set Value of oReport_edt to (StrJoinFromArray(asLines, (Character(13) + Character(10))))
    End_Procedure

    // The workspace in the field, analyzed; False when there is none or it could not be read (the report says why).
    Function AnalyzeWorkspace Returns Boolean
        tBuilderWorkspace WS
        tBuilderResult R
        String sSws

        Get Value of oWorkspace_fm to sSws
        Move (Trim(sSws)) to sSws
        If (sSws = "") Begin
            Send FTInfoBox "Choose a workspace first: the .sws file of the workspace to analyze." "Analyze"
            Function_Return False
        End
        Send Cursor_Wait of Cursor_Control
        Get ReadWorkspace of oBuilder sSws to WS
        Get Analyze of oBuilder WS to R
        Send Cursor_Ready of Cursor_Control
        Set pResult to R
        Set psAnalyzed to sSws
        Send ShowReport
        If (WS.sError <> "") Begin
            Function_Return False
        End
        Send WriteString of ghoApplication CS_BuilderSettings CS_BuilderWorkspace sSws
        Function_Return True
    End_Function

    Procedure WriteTestStubs
        tBuilderResult R
        String[] asLog
        String sSws sFolder
        Boolean bOk

        Get Value of oWorkspace_fm to sSws
        If ((Trim(sSws) <> psAnalyzed(Self)) or (psAnalyzed(Self) = "")) Begin
            If (AnalyzeWorkspace(Self) = False) Begin
                Procedure_Return
            End
        End
        Get pResult to R
        If (R.WS.sError <> "") Begin
            Procedure_Return
        End
        If (SizeOfArray(R.aRisk) = 0) Begin
            Send FTInfoBox "Every method worth a test is called by a test already: there is nothing to write a stub for." "Write test stubs"
            Procedure_Return
        End
        Get StubFolder of oBuilder R.WS.sHome to sFolder
        Send Cursor_Wait of Cursor_Control
        Get SaveRun of oBuilder R (TopWanted(Self)) True sFolder True (&asLog) to bOk
        Send Cursor_Ready of Cursor_Control
        Set Value of oOutput_fm to sFolder
        Send FTInfoBox (StrJoinFromArray(asLog, (Character(13) + Character(10))) + Character(13) + Character(10) + Character(13) + Character(10) + "Folder: " + sFolder) "Write test stubs"
    End_Procedure

    // A DFUnit test program for the workspace, ready to build (cTestBuilder's SetUpTestProgram), after a Yes: it
    // changes the workspace file.
    Procedure SetUpTestProgram
        tBuilderResult R
        String[] asLog
        String sSws sFolder sCRLF sHow
        Integer iResult iAnswer
        Boolean bInstall

        Move (Character(13) + Character(10)) to sCRLF
        Get Value of oWorkspace_fm to sSws
        If ((Trim(sSws) <> psAnalyzed(Self)) or (psAnalyzed(Self) = "")) Begin
            If (AnalyzeWorkspace(Self) = False) Begin
                Procedure_Return
            End
        End
        Get pResult to R
        If (R.WS.sError <> "") Begin
            Procedure_Return
        End
        Get TestFolder of oBuilder R.WS.sHome to sFolder
        Get FTYesNoBox ("Set up a DFUnit test program for " + R.WS.sName + "?" + sCRLF + sCRLF + ;
            "The test program, its root fixture and the test stubs for the methods the combo names go into a new folder: " + sFolder + sCRLF + sCRLF + ;
            "The workspace file is changed to name the DFUnit library, that folder and the test program. The old one is kept beside it, as a .bak file." + sCRLF + sCRLF + ;
            "If the workspace is open in the Studio, close it first.") "Set up test program" MB_DEFBUTTON1 to iAnswer
        If (iAnswer <> MBR_Yes) Begin
            Procedure_Return
        End

        // DFUnit: installed now, or left to the user - asked only when the workspace has none
        Move False to bInstall
        If (WorkspaceHasDFUnit(oBuilder, R) = False) Begin
            If (DfCliFile(oBuilder) = "") Begin
                Move "The Studio installs it the next time it opens the workspace (DataFlex's df-cli.exe is not on this computer)." to sHow
            End
            Else Begin
                Move "It is installed now, by DataFlex's df-cli (from GitHub) - that can take a minute." to sHow
            End
            Get FTYesNoBox ("DFUnit is not in " + R.WS.sName + " - neither as a library nor as a package - and the test program needs it." + sCRLF + sCRLF + ;
                "Install DFUnit?" + sCRLF + sCRLF + ;
                "Yes: DFUnit " + CS_BuilderDFUnitVersion + " is added to the workspace file as a package. " + sHow + sCRLF + sCRLF + ;
                "No: the test program is set up without it. Add DFUnit to the workspace yourself - as a library or a package - before you compile it.") "Install DFUnit" MB_DEFBUTTON1 to iAnswer
            Move (iAnswer = MBR_Yes) to bInstall
        End

        Send Cursor_Wait of Cursor_Control
        Get SetUpTestProgram of oBuilder R (TopWanted(Self)) bInstall (&asLog) to iResult
        Send Cursor_Ready of Cursor_Control
        If (iResult <> CI_BuilderSetUpRefused) Begin
            Set Value of oOutput_fm to sFolder
        End
        // The workspace file has changed: the next step analyzes it again
        If (iResult = CI_BuilderSetUpDone or iResult = CI_BuilderSetUpNotInstalled) Begin
            Set psAnalyzed to ""
        End
        Send FTInfoBox (StrJoinFromArray(asLog, sCRLF)) "Set up test program"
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

    Object oAnalyze_btn is a cRDCButton
        Set Size to 13 70
        Set Location to 28 70
        Set Label to "Analyze"
        Set psToolTip to "Read the workspace and show which methods to unit test first - nothing is written"
        Set Default_State to True

        Procedure OnClick
            Boolean bOk
            Get AnalyzeWorkspace to bOk
        End_Procedure
    End_Object

    Object oTop_cf is a cRDCComboForm
        Set Size to 13 140
        Set Location to 46 70
        Set Label to "Stubs for:"
        Set Label_Justification_Mode to JMode_Right
        Set Label_Col_Offset to 2
        Set Entry_State to False
        Set psToolTip to "How many of the riskiest methods are named first in the report, and get a test stub"

        Procedure Combo_Fill_List
            Send Combo_Add_Item "20 riskiest methods"
            Send Combo_Add_Item "50 riskiest methods"
            Send Combo_Add_Item "100 riskiest methods"
            Send Combo_Add_Item "All methods worth a test"
        End_Procedure

        Procedure End_Construct_Object
            Forward Send End_Construct_Object
            Send Combo_Fill_List
            Set Value to (Combo_Value(Self, 0))
        End_Procedure

        // The report follows the choice, once there is one
        Procedure OnChange
            If (psAnalyzed(oTestBuilder) <> "") Begin
                Send ShowReport
            End
        End_Procedure
    End_Object

    Object oWrite_btn is a cRDCButton
        Set Size to 13 90
        Set Location to 46 214
        Set Label to "Write test stubs"
        Set psToolTip to "Write the report and the test stubs into the workspace's DFUnitTestBuilder folder - the last run's files there go to the Recycle Bin"

        Procedure OnClick
            Send WriteTestStubs
        End_Procedure
    End_Object

    Object oSetUp_btn is a cRDCButton
        Set Size to 13 100
        Set Location to 46 308
        Set Label to "Set up test program..."
        Set psToolTip to "A DFUnit test program for a workspace that has none, ready to build: written into the workspace's UnitTests folder, and named in the workspace file"

        Procedure OnClick
            Send SetUpTestProgram
        End_Procedure
    End_Object

    Object oOutput_fm is a cRDCForm
        Set Size to 13 440
        Set Location to 64 70
        Set Label to "Written to:"
        Set Label_Justification_Mode to JMode_Right
        Set Label_Col_Offset to 2
        Set Enabled_State to False
        Set psToolTip to "The folder the last Write test stubs wrote into"
        Set peAnchors to anTopLeftRight
    End_Object

    Object oOpen_btn is a cRDCButton
        Set Size to 13 70
        Set Location to 64 514
        Set Label to "Open"
        Set psToolTip to "Show the folder in Explorer"
        Set peAnchors to anTopRight

        Procedure OnClick
            String sFolder
            Get Value of oOutput_fm to sFolder
            If (Trim(sFolder) = "") Begin
                Send FTInfoBox "Nothing is written yet: Write test stubs writes the report and the stubs into a folder of its own." "Open"
                Procedure_Return
            End
            Send vShellExecute "open" sFolder "" ""
        End_Procedure
    End_Object

    Object oReport_edt is a cTextEdit
        Set Size to 238 574
        Set Location to 84 10
        Set Read_Only_State to True
        Set Typeface to "Consolas"
        Set FontPointHeight to 9
        Set peAnchors to anAll
    End_Object

    Procedure End_Construct_Object
        String sSws
        Forward Send End_Construct_Object
        Get ReadString of ghoApplication CS_BuilderSettings CS_BuilderWorkspace "" to sSws
        Set Value of oWorkspace_fm to sSws
        Send BuilderDarkView Self
    End_Procedure

End_Object

Attribute VB_Name = "BrochureDesignPro"
Option Explicit

Public Sub BDP_GenerateLibrary()
    RunGenerator ""
End Sub

Public Sub BDP_GenerateById()
    Dim componentIds As String
    componentIds = UCase$(Trim$(InputBox("Space-separated IDs, e.g. A03 B01 C01 D07", "Brochure Design Pro")))
    If Len(componentIds) = 0 Then Exit Sub

    Dim inputPart As Variant
    Dim checkedIds As String
    For Each inputPart In Split(componentIds, " ")
        If Len(inputPart) > 0 Then
            If Not CStr(inputPart) Like "[A-F]##" Then
                MsgBox "Expected an ID such as A03.", vbExclamation
                Exit Sub
            End If
            If Len(checkedIds) > 0 Then checkedIds = checkedIds & ","
            checkedIds = checkedIds & CStr(inputPart)
        End If
    Next inputPart
    RunGenerator " -IdList " & Quote(checkedIds)
End Sub

Public Sub BDP_GenerateProject()
    Dim projectPath As String
    projectPath = Trim$(InputBox("Full path to the UTF-8 project JSON", "Brochure Design Pro"))
    If Len(projectPath) = 0 Then Exit Sub
    If InStr(projectPath, """") > 0 Or LCase$(Right$(projectPath, 5)) <> ".json" Then
        MsgBox "Enter the full path of a .json file without quote marks.", vbExclamation
        Exit Sub
    End If
    RunGenerator " -Project " & Quote(projectPath) & " -Mode Book"
End Sub

Private Sub RunGenerator(ByVal options As String)
    On Error GoTo Failed
    Dim root As String
    root = Trim$(InputBox("Select the unpacked plugin folder containing Generate-CDR.cmd", _
                         "Brochure Design Pro", GetSetting("BrochureDesignPro", "Windows", "Root", "")))
    If Len(root) = 0 Then Exit Sub
    If InStr(root, """") > 0 Then
        MsgBox "Enter the folder path without quote marks.", vbExclamation
        Exit Sub
    End If
    If Right$(root, 1) = "\" Then root = Left$(root, Len(root) - 1)

    Dim script As String
    script = root & "\skills\brochure-design-pro\tools\Generate-CDR.ps1"
    If Len(Dir$(script)) = 0 Then
        MsgBox "Generate-CDR.ps1 was not found in the selected folder.", vbExclamation
        Exit Sub
    End If
    SaveSetting "BrochureDesignPro", "Windows", "Root", root
    Dim command As String
    command = "powershell.exe -NoLogo -NoProfile -NoExit -ExecutionPolicy Bypass -File " & _
              Quote(script) & " -OutputRoot " & Quote(root & "\Generated") & options
    Shell command, vbNormalFocus
    Exit Sub
Failed:
    MsgBox Err.Description, vbExclamation, "Brochure Design Pro"
End Sub

Private Function Quote(ByVal value As String) As String
    Quote = """" & value & """"
End Function

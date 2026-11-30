program TWINDOS;
{
  TWIN - Two-panel file manager for TP 3.01A 
  Copyright (c) 2026 Ralf Kammel
  SPDX-License-Identifier: MIT
  See LICENSE for the full license text.

  Version v1.0 : Original version by Ralf Kammel
  
  ============================================================================ 
  (c) November 2026, X-Lent Electronics
  Version v2.0 : Ported to MS-DOS v2.11 for the V20-MBC
                 Compiles with Turbo Pascal v3.00B generic DOS version
  
   To compile, make sure TWININC.PAS is as well present in the compile folder   
 }

const
  MaxFiles = 240;
  BufRecs = 8;
  ESC = #27;

type
  FileName = string[12];
  FreeString = string[16];
  DateString = string[8];
  PathString = string[64];
  LineString = string[132];

  Registers = record
    AX, BX, CX, DX, BP, SI, DI, DS, ES, Flags: Integer;
  end;

var
  Files: array[1..2, 1..MaxFiles] of FileName;
  FileSizes: array[1..2, 1..MaxFiles] of Integer;
  FileDates: array[1..2, 1..MaxFiles] of Integer;
  IsDir: array[1..2, 1..MaxFiles] of Boolean;
  FileCount: array[1..2] of Integer;
  DriveNo: array[1..2] of Integer;
  CurrentPath: array[1..2] of PathString;
  FreeSpaceText: array[1..2] of FreeString;
  Selected: array[1..2] of Integer;
  FirstLine: array[1..2] of Integer;
  Truncated: array[1..2] of Boolean;
  DTA: array[0..42] of Byte;
  SearchPath: array[0..79] of Char;
  EmptyRowStr: LineString;
  ScreenRows: Integer;
  ScreenCols: Integer;
  Rows: Integer;
  PanelWidth: Integer;
  InnerWidth: Integer;
  ColSep1: Integer;
  ColSize: Integer;
  ColSep2: Integer;
  ColDate: Integer;
  DateMode: Integer; { 0 = Off, 1 = DD-MM-YY, 2 = YY-MM-DD }
  Active: Integer;
  Key, Key2, Key3: Char;
  StatusText: string[78];
  Quit: Boolean;
  Redraw: Boolean;
  AskSize: Boolean;
  ParamIndex: Integer;
  Regs: Registers;

{$I TWININC.PAS}

procedure ChangeDrive(P: Integer);
var
  Ch: Char;
  D: Integer;
begin
  AnsiGotoXY(1, ScreenRows - 1);
  Write(ESC, '[1;32;40m', 'Drive A-P (ESC cancels): ');
  ClrEol;
  Read(Kbd, Ch);
  Write(ESC, '[0;37;40m');
  if (Ch >= 'a') and (Ch <= 'z') then
    Ch := Chr(Ord(Ch) - Ord('a') + Ord('A'));
  if (Ch >= 'A') and (Ch <= 'P') then
  begin
    D := Ord(Ch) - Ord('A') + 1;
    DriveNo[P] := D;
    CurrentPath[P] := '\';
    Selected[P] := 1;
    LoadDirectory(P);
    DrawPanelHeader(P);
    DrawPanelFiles(P);
    StatusText := 'Drive ' + DriveLetter(D) + ': loaded.';
  end
  else
    StatusText := 'Drive change cancelled.';
  SetStatus(StatusText);
end;

procedure MakeNewDirectory;
var
  P, I, Err, BaseLen, ExtLen: Integer;
  NewDir: FileName;
  DirSpec: PathString;
  Ch: Char;
  Cancelled, InExtension, ValidName: Boolean;
begin
  P := Active;
  NewDir := '';
  Cancelled := False;
  AnsiGotoXY(1, ScreenRows - 1);
  Write(ESC, '[1;32;40m', 'New directory name (8.3, ESC cancels): ');
  ClrEol;
  Write(ESC, '[0;37;40m');
  repeat
    Read(Kbd, Ch);
    if Ch = ESC then
      Cancelled := True
    else if Ch = #13 then
    begin
    end
    else if (Ch = #8) or (Ch = #127) then
    begin
      if Length(NewDir) > 0 then
      begin
        NewDir := Copy(NewDir, 1, Length(NewDir) - 1);
        Write(#8, ' ', #8);
      end;
    end
    else if Length(NewDir) < 12 then
    begin
      if (Ch >= 'a') and (Ch <= 'z') then
        Ch := Chr(Ord(Ch) - Ord('a') + Ord('A'));
      NewDir := NewDir + Ch;
      Write(Ch);
    end;
  until (Ch = #13) or Cancelled;

  if Cancelled then
    StatusText := 'Mkdir cancelled.'
  else if Length(NewDir) = 0 then
    StatusText := 'No directory name entered.'
  else
  begin
    BaseLen := 0;
    ExtLen := 0;
    InExtension := False;
    ValidName := True;
    for I := 1 to Length(NewDir) do
    begin
      Ch := NewDir[I];
      if Ch = '.' then
      begin
        if InExtension or (BaseLen = 0) then
          ValidName := False;
        InExtension := True;
      end
      else
      begin
        if (Ch <= ' ') or (Ch = ':') or (Ch = '*') or
           (Ch = '?') or (Ch = ';') or (Ch = ',') or
           (Ch = '=') or (Ch = '[') or (Ch = ']') or
           (Ch = '<') or (Ch = '>') or (Ch = '/') or
           (Ch = '\') or (Ch = '|') then
          ValidName := False;
        if InExtension then
          ExtLen := ExtLen + 1
        else
          BaseLen := BaseLen + 1;
      end;
    end;
    if (BaseLen > 8) or (ExtLen > 3) then
      ValidName := False;
    if InExtension and (ExtLen = 0) then
      ValidName := False;
    if not ValidName then
      StatusText := 'Invalid directory name (8.3).'
    else
    begin
      DirSpec := MakeFullSpec(P, NewDir);
      {$I-}
      MkDir(DirSpec);
      {$I+}
      Err := IOresult;
      if Err <> 0 then
        StatusText := 'Cannot create directory.'
      else
      begin
        LoadDirectory(P);
        for I := 1 to FileCount[P] do
          if IsDir[P, I] and (Files[P, I] = NewDir) then
            Selected[P] := I;
        EnsureVisible(P);
        DrawPanelHeader(P);
        DrawPanelFiles(P);
        StatusText := 'Directory created: ' + NewDir;
      end;
    end;
  end;
  SetStatus(StatusText);
end;

procedure CopySelected;
var
  SrcPanel, DstPanel, I, BytesRead, Err: Integer;
  SrcName, DstName: PathString;
  SourceFile, DestFile: file;
  Buffer: array[0..1023] of Byte;
  Ch: Char;
  SourceOpen, DestOpen, Proceed, CopyOK: Boolean;
begin
  SourceOpen := False;
  DestOpen := False;
  Proceed := False;
  CopyOK := False;
  if FileCount[Active] = 0 then
    StatusText := 'No file selected in active panel.'
  else if IsDir[Active, Selected[Active]] then
    StatusText := 'Cannot copy a directory.'
  else
  begin
    SrcPanel := Active;
    if SrcPanel = 1 then
      DstPanel := 2
    else
      DstPanel := 1;
    SrcName := MakeFullSpec(SrcPanel, Files[SrcPanel, Selected[SrcPanel]]);
    DstName := MakeFullSpec(DstPanel, Files[SrcPanel, Selected[SrcPanel]]);
    if SrcName = DstName then
      StatusText := 'Source and destination are identical.'
    else
    begin
      Assign(SourceFile, SrcName);
      {$I-}
      Reset(SourceFile, 1);
      {$I+}
      Err := IOresult;
      if Err <> 0 then
        StatusText := 'Cannot open source file.'
      else
      begin
        SourceOpen := True;
        Assign(DestFile, DstName);
        {$I-}
        Reset(DestFile, 1);
        {$I+}
        Err := IOresult;
        if Err = 0 then
        begin
          {$I-}
          Close(DestFile);
          {$I+}
          Err := IOresult;
          if Err <> 0 then
            StatusText := 'Cannot check destination file.'
          else
          begin
            AnsiGotoXY(1, ScreenRows - 1);
            Write(ESC, '[1;32;40m', 'Destination exists. Overwrite (Y/N)? ');
            ClrEol;
            Read(Kbd, Ch);
            Write(ESC, '[0;37;40m');
            if (Ch = 'Y') or (Ch = 'y') then
              Proceed := True
            else
              StatusText := 'Copy cancelled.';
          end;
        end
        else
          Proceed := True;
        if Proceed then
        begin
          Assign(DestFile, DstName);
          {$I-}
          Rewrite(DestFile, 1);
          {$I+}
          Err := IOresult;
          if Err <> 0 then
            StatusText := 'Cannot create destination file.'
          else
          begin
            DestOpen := True;
            CopyOK := True;
            repeat
              BytesRead := 0;
              {$I-}
              BlockRead(SourceFile, Buffer, 1024, BytesRead);
              {$I+}
              Err := IOresult;
              if Err <> 0 then
              begin
                CopyOK := False;
                StatusText := 'Error reading source file.';
              end
              else if BytesRead > 0 then
              begin
                {$I-}
                BlockWrite(DestFile, Buffer, BytesRead);
                {$I+}
                Err := IOresult;
                if Err <> 0 then
                begin
                  CopyOK := False;
                  StatusText := 'Error writing destination file.';
                end;
              end;
            until (not CopyOK) or (BytesRead < 1024);
          end;
        end;
      end;
    end;
    if SourceOpen then
    begin
      {$I-}
      Close(SourceFile);
      {$I+}
      Err := IOresult;
      if Err <> 0 then
      begin
        CopyOK := False;
        StatusText := 'Error closing source file.';
      end;
    end;
    if DestOpen then
    begin
      {$I-}
      Close(DestFile);
      {$I+}
      Err := IOresult;
      if Err <> 0 then
      begin
        CopyOK := False;
        StatusText := 'Error closing destination file.';
      end;
    end;
    if CopyOK then
    begin
      LoadDirectory(DstPanel);
      for I := 1 to FileCount[DstPanel] do
        if Files[DstPanel, I] = Files[SrcPanel, Selected[SrcPanel]] then
          Selected[DstPanel] := I;
      EnsureVisible(DstPanel);
      DrawPanelHeader(DstPanel);
      DrawPanelFiles(DstPanel);
      StatusText := 'File copied to ' + DriveLetter(DriveNo[DstPanel]) + ':' + CurrentPath[DstPanel];
    end;
  end;
  SetStatus(StatusText);
end;

procedure DeleteSelected;
var
  P, OldIndex, Err: Integer;
  DeleteName: FileName;
  DeleteSpec: PathString;
  DeleteFile: file;
  Ch: Char;
begin
  if FileCount[Active] = 0 then
    SetStatus('No file selected in active panel.')
  else if IsDir[Active, Selected[Active]] then
  begin
    P := Active;
    OldIndex := Selected[P];
    DeleteName := Files[P, OldIndex];
    if DeleteName = '..' then
      SetStatus('Cannot delete parent directory.')
    else
    begin
      DeleteSpec := MakeFullSpec(P, DeleteName);
      AnsiGotoXY(1, ScreenRows - 1);
      Write(ESC, '[1;32;40m', 'Remove empty directory ', DeleteName, ' (Y/N)? ');
      ClrEol;
      Read(Kbd, Ch);
      Write(ESC, '[0;37;40m');
      if (Ch = 'Y') or (Ch = 'y') then
      begin
        {$I-}
        RmDir(DeleteSpec);
        {$I+}
        Err := IOresult;
        if Err <> 0 then
          StatusText := 'Cannot remove directory (not empty?).'
        else
        begin
          LoadDirectory(P);
          if FileCount[P] > 0 then
          begin
            if OldIndex > FileCount[P] then
              OldIndex := FileCount[P];
            Selected[P] := OldIndex;
            EnsureVisible(P);
          end;
          DrawPanelHeader(P);
          DrawPanelFiles(P);
          StatusText := 'Removed directory: ' + DeleteName;
        end;
      end
      else
        StatusText := 'Delete cancelled.';
      SetStatus(StatusText);
    end;
  end
  else
  begin
    P := Active;
    OldIndex := Selected[P];
    DeleteName := Files[P, OldIndex];
    DeleteSpec := MakeFullSpec(P, DeleteName);
    AnsiGotoXY(1, ScreenRows - 1);
    Write(ESC, '[1;32;40m', 'Delete file ', DeleteName, ' (Y/N)? ');
    ClrEol;
    Read(Kbd, Ch);
    Write(ESC, '[0;37;40m');
    if (Ch = 'Y') or (Ch = 'y') then
    begin
      Assign(DeleteFile, DeleteSpec);
      {$I-}
      Erase(DeleteFile);
      {$I+}
      Err := IOresult;
      if Err <> 0 then
        StatusText := 'Cannot delete file.'
      else
      begin
        LoadDirectory(P);
        if FileCount[P] > 0 then
        begin
          if OldIndex > FileCount[P] then
            OldIndex := FileCount[P];
          Selected[P] := OldIndex;
          EnsureVisible(P);
        end;
        DrawPanelHeader(P);
        DrawPanelFiles(P);
        StatusText := 'Deleted: ' + DeleteName;
      end;
    end
    else
      StatusText := 'Delete cancelled.';
    SetStatus(StatusText);
  end;
end;

procedure DrawViewerPage(Name: FileName);
begin
  NormVideo;
  Write(ESC, '[0;37;40m');
  ClrScr;
  AnsiGotoXY(1, 1);
  Write(ESC, '[7m', 'File: ', Name);
  ClrEol;
  Write(ESC, '[0;37;40m');
  AnsiGotoXY(1, ScreenRows - 1);
  Write(ESC, '[1;32;40m', 'Any key: next page  Q or ESC: quit');
  ClrEol;
  Write(ESC, '[0;37;40m');
  DrawCommandLine;
end;

procedure AdvanceViewerLine(var Row, Col: Integer;
  var StopView: Boolean; Name: FileName);
begin
  Row := Row + 1;
  Col := 1;
  if Row > ScreenRows - 2 then
  begin
    AnsiGotoXY(1, ScreenRows - 1);
    Write(ESC, '[1;32;40m', 'Any key: next page  Q or ESC: quit');
    ClrEol;
    Read(Kbd, Key);
    Write(ESC, '[0;37;40m');
    if (Key = 'q') or (Key = 'Q') or (Key = ESC) then
      StopView := True
    else
    begin
      DrawViewerPage(Name);
      Row := 2;
      Col := 1;
    end;
  end;
end;

procedure ShowSelected;
var
  P, I, Err, BytesRead, Code, Row, Col: Integer;
  Name: FileName;
  ViewSpec: PathString;
  ViewFile: file;
  ViewBuffer: array[0..127] of Byte;
  StopView, ReadError, LastCR, EOFSeen, FirstBlock: Boolean;
begin
  if FileCount[Active] = 0 then
    StatusText := 'No file selected in active panel.'
  else if IsDir[Active, Selected[Active]] then
    StatusText := 'Press ENTER to open directory.'
  else
  begin
    P := Active;
    Name := Files[P, Selected[P]];
    if (Length(Name) >= 4) and
      ((Copy(Name, Length(Name) - 3, 4) = '.COM') or
       (Copy(Name, Length(Name) - 3, 4) = '.EXE')) then
      StatusText := 'COM, EXE or tokenized files cannot be displayed.'
    else
    begin
      ViewSpec := MakeFullSpec(P, Name);
      Assign(ViewFile, ViewSpec);
      {$I-}
      Reset(ViewFile, 1);
      {$I+}
      Err := IOresult;
      if Err <> 0 then
        StatusText := 'Cannot open file.'
      else
      begin
        StopView := False;
        ReadError := False;
        LastCR := False;
        EOFSeen := False;
        FirstBlock := True;
        Row := 2;
        Col := 1;
        repeat
          BytesRead := 0;
          {$I-}
          BlockRead(ViewFile, ViewBuffer, 128, BytesRead);
          {$I+}
          Err := IOresult;
          if Err <> 0 then
          begin
            ReadError := True;
            StopView := True;
          end
          else if BytesRead > 0 then
          begin
            if FirstBlock then
            begin
              FirstBlock := False;
              if (Length(Name) >= 4) and
                 (Copy(Name, Length(Name) - 3, 4) = '.BAS') and
                 (ViewBuffer[0] = 255) then
              begin
                StopView := True;
                StatusText := 'COM, EXE or tokenized files cannot be displayed.';
              end
              else
                DrawViewerPage(Name);
            end;
            if not StopView then
            begin
              for I := 0 to BytesRead - 1 do
              begin
                if not EOFSeen and not StopView then
                begin
                  Code := ViewBuffer[I];
                  if Code = 26 then
                    EOFSeen := True
                  else if Code = 13 then
                  begin
                    LastCR := True;
                    AdvanceViewerLine(Row, Col, StopView, Name);
                  end
                  else if Code = 10 then
                  begin
                    if not LastCR then
                      AdvanceViewerLine(Row, Col, StopView, Name);
                    LastCR := False;
                  end
                  else
                  begin
                    LastCR := False;
                    if Col > ScreenCols then
                      AdvanceViewerLine(Row, Col, StopView, Name);
                    if not StopView then
                    begin
                      AnsiGotoXY(Col, Row);
                      if (Code >= 32) and (Code <> 127) then
                        Write(Chr(Code))
                      else if Code = 9 then
                        Write(' ')
                      else
                        Write('.');
                      Col := Col + 1;
                    end;
                  end;
                end;
              end;
            end;
          end;
        until (BytesRead = 0) or EOFSeen or StopView;

        if FirstBlock and (not ReadError) then
          DrawViewerPage(Name);

        {$I-}
        Close(ViewFile);
        {$I+}
        Err := IOresult;
        if ReadError then
          StatusText := 'Error reading file.'
        else if Err <> 0 then
          StatusText := 'Error closing file.'
        else
        begin
          if not StopView then
          begin
            AnsiGotoXY(1, ScreenRows - 1);
            Write(ESC, '[1;32;40m', 'End of file. Press any key to return...');
            ClrEol;
            Read(Kbd, Key);
            Write(ESC, '[0;37;40m');
          end;
          if StatusText <> 'COM, EXE or tokenized files cannot be displayed.' then
            StatusText := 'View finished.';
        end;
      end;
    end;
  end;
end;

procedure RenameSelected;
var
  P, I, Err, BaseLen, ExtLen: Integer;
  NewName: FileName;
  OldSpec, NewSpec: PathString;
  RenFile: file;
  Ch: Char;
  Cancelled, InExtension, ValidName: Boolean;
begin
  if FileCount[Active] = 0 then
    SetStatus('No file selected in active panel.')
  else if IsDir[Active, Selected[Active]] then
    SetStatus('Cannot rename a directory.')
  else
  begin
    P := Active;
    NewName := '';
    Cancelled := False;
    AnsiGotoXY(1, ScreenRows - 1);
    Write(ESC, '[1;32;40m', 'New name 8.3, ESC cancels: ');
    ClrEol;
    Write(ESC, '[0;37;40m');
    repeat
      Read(Kbd, Ch);
      if Ch = ESC then
        Cancelled := True
      else if Ch = #13 then
      begin
      end
      else if (Ch = #8) or (Ch = #127) then
      begin
        if Length(NewName) > 0 then
        begin
          NewName := Copy(NewName, 1, Length(NewName) - 1);
          Write(#8, ' ', #8);
        end;
      end
      else if Length(NewName) < 12 then
      begin
        if (Ch >= 'a') and (Ch <= 'z') then
          Ch := Chr(Ord(Ch) - Ord('a') + Ord('A'));
        NewName := NewName + Ch;
        Write(Ch);
      end;
    until (Ch = #13) or Cancelled;
    if Cancelled then
      StatusText := 'Rename cancelled.'
    else if Length(NewName) = 0 then
      StatusText := 'No new name entered.'
    else
    begin
      BaseLen := 0;
      ExtLen := 0;
      InExtension := False;
      ValidName := True;
      for I := 1 to Length(NewName) do
      begin
        Ch := NewName[I];
        if Ch = '.' then
        begin
          if InExtension or (BaseLen = 0) then
            ValidName := False;
          InExtension := True;
        end
        else
        begin
          if (Ch <= ' ') or (Ch = ':') or (Ch = '*') or
             (Ch = '?') or (Ch = ';') or (Ch = ',') or
             (Ch = '=') or (Ch = '[') or (Ch = ']') or
             (Ch = '<') or (Ch = '>') or (Ch = '/') or
             (Ch = '') or (Ch = '|') then
            ValidName := False;
          if InExtension then
            ExtLen := ExtLen + 1
          else
            BaseLen := BaseLen + 1;
        end;
      end;
      if (BaseLen > 8) or (ExtLen > 3) then
        ValidName := False;
      if InExtension and (ExtLen = 0) then
        ValidName := False;
      if not ValidName then
        StatusText := 'Invalid file name (8.3).'
      else if NewName = Files[P, Selected[P]] then
        StatusText := 'The name is unchanged.'
      else
      begin
        OldSpec := MakeFullSpec(P, Files[P, Selected[P]]);
        NewSpec := MakeFullSpec(P, NewName);
        Assign(RenFile, OldSpec);
        {$I-}
        Rename(RenFile, NewSpec);
        {$I+}
        Err := IOresult;
        if Err <> 0 then
          StatusText := 'Rename failed.'
        else
        begin
          LoadDirectory(P);
          for I := 1 to FileCount[P] do
            if Files[P, I] = NewName then
              Selected[P] := I;
          EnsureVisible(P);
          DrawPanelFiles(P);
          StatusText := 'Renamed to ' + NewName;
        end;
      end;
    end;
    SetStatus(StatusText);
  end;
end;

procedure ShowHelp;
begin
  NormVideo;
  Write(ESC, '[0;37;40m');
  ClrScr;
  WriteLn('===========================================================');
  WriteLn(ESC, '[1;32m', '               TWIN File Manager - HELP', ESC, '[0m');
  WriteLn('===========================================================');
  WriteLn;
  WriteLn('                 (c) 2026, Ralf Kammel');
  WriteLn;
  WriteLn('           Ported to MS-DOS for the V20-MBC');
  WriteLn('                   Running 8088 mode');
  WriteLn;
  WriteLn('                 by X-Lent Electronics');
  WriteLn('                      Version v2.0');
  WriteLn;
  WriteLn(ESC, '[1m', 'Command line options:', ESC, '[0m');
  WriteLn('  /S           Terminal setup: choose Columns (80..132)');
  WriteLn('               and Rows (15..60). Default is 90x40.');
  WriteLn;
  WriteLn(ESC, '[1m', 'Navigation & Commands:', ESC, '[0m');
  WriteLn('  Up / Down    Move file selection bar');
  WriteLn('  PgUp / PgDn  Scroll one page up / down (or W / Z)');
  WriteLn('  Left / Right Switch active panel (Left / Right)');
  WriteLn('  ENTER        Open selected directory (.. goes up)');
  WriteLn('  Backspace    Go to parent directory');
  WriteLn('  C            Copy selected file to the other panel');
  WriteLn('  D            Delete selected file or empty directory');
  WriteLn('  R            Rename selected file (8.3 format)');
  WriteLn('  S            Show contents of Text or ASCII files');
  WriteLn('               COM, EXE or tokenized files not supported');
  WriteLn('  M            Make new directory (Mkdir)');
  WriteLn('  L            Log / Change drive (A-P) for active panel');
  WriteLn('  T            Toggle Date column (Off / DD-MM-YY / YY-MM-DD)');
  WriteLn('  H            Show this help screen');
  WriteLn('  Q            Quit TWINDOS and return to MS-DOS');
  WriteLn;
  WriteLn('===========================================================');
  AnsiGotoXY(1, ScreenRows - 1);
  Write(ESC, '[1;32;40m', 'Press any key to return to TWIN...');
  ClrEol;
  Read(Kbd, Key);
  Write(ESC, '[0m', ESC, '[37;40m');
  StatusText := 'Help closed.';
end;

{ Main program }
begin
  Active := 1;
  Quit := False;
  AskSize := False;
  DateMode := 0;

  for ParamIndex := 1 to ParamCount do
  begin
    if (ParamStr(ParamIndex) = '/s') or
       (ParamStr(ParamIndex) = '/S') then
      AskSize := True;
  end;

  ShowBanner;
  SetupScreen;

  DriveNo[1] := GetInitialDrive;
  CurrentPath[1] := GetInitialPath(DriveNo[1]);
  FreeSpaceText[1] := '...';
  if DriveNo[1] = 1 then
    DriveNo[2] := 2
  else
    DriveNo[2] := 1;
  CurrentPath[2] := GetInitialPath(DriveNo[2]);
  FreeSpaceText[2] := '...';

  FileCount[1] := 0;
  FileCount[2] := 0;
  Selected[1] := 0;
  Selected[2] := 0;
  FirstLine[1] := 1;
  FirstLine[2] := 1;
  Truncated[1] := False;
  Truncated[2] := False;

  StatusText := 'Loading ' + DriveLetter(DriveNo[1]) + ':...';
  DrawScreen;
  LoadDirectory(1);
  DrawPanelHeader(1);
  DrawPanelFiles(1);

  SetStatus('Loading ' + DriveLetter(DriveNo[2]) + ':...');
  LoadDirectory(2);
  DrawPanelHeader(2);
  DrawPanelFiles(2);

  SetStatus('Arrows Move/Switch | ENTER Open Dir | H Help');

  repeat
    Read(Kbd, Key);
    Redraw := False;
    if Key = #27 then
    begin
      Read(Kbd, Key2);
      if (Key2 = '[') or (Key2 = 'O') then
      begin
        Read(Kbd, Key3);
        if Key3 = 'A' then
          MoveSelection(Active, -1)
        else if Key3 = 'B' then
          MoveSelection(Active, 1)
        else if Key3 = '5' then
        begin
          Read(Kbd, Key3);
          if Key3 = '~' then
            MoveSelection(Active, -(Rows - 1));
        end
        else if Key3 = '6' then
        begin
          Read(Kbd, Key3);
          if Key3 = '~' then
            MoveSelection(Active, Rows - 1);
        end
        else if (Key3 = 'D') and (Active = 2) then
        begin
          Active := 1;
          if FileCount[2] > 0 then
            DrawFileRow(2, Selected[2]);
          if FileCount[1] > 0 then
            DrawFileRow(1, Selected[1]);
          DrawPanelHeader(1);
          DrawPanelHeader(2);
          SetStatus('');
        end
        else if (Key3 = 'C') and (Active = 1) then
        begin
          Active := 2;
          if FileCount[1] > 0 then
            DrawFileRow(1, Selected[1]);
          if FileCount[2] > 0 then
            DrawFileRow(2, Selected[2]);
          DrawPanelHeader(1);
          DrawPanelHeader(2);
          SetStatus('');
        end;
      end;
    end
    else if (Key = 'w') or (Key = 'W') then
      MoveSelection(Active, -(Rows - 1))
    else if (Key = 'z') or (Key = 'Z') then
      MoveSelection(Active, Rows - 1)
    else if Key = #13 then
      EnterDirectory(Active)
    else if (Key = #8) or (Key = #127) then
      GoParentDirectory(Active)
    else if (Key = 'l') or (Key = 'L') then
      ChangeDrive(Active)
    else if (Key = 'm') or (Key = 'M') then
      MakeNewDirectory
    else if (Key = 't') or (Key = 'T') then
      ToggleDateMode
    else if (Key = 'c') or (Key = 'C') then
      CopySelected
    else if (Key = 'd') or (Key = 'D') then
      DeleteSelected
    else if (Key = 'r') or (Key = 'R') then
      RenameSelected
    else if (Key = 's') or (Key = 'S') then
    begin
      ShowSelected;
      Redraw := True;
    end
    else if (Key = 'h') or (Key = 'H') then
    begin
      ShowHelp;
      Redraw := True;
    end
    else if (Key = 'q') or (Key = 'Q') then
      Quit := True;
    if not Quit and Redraw then
      DrawScreen;
  until Quit;

  SetDTA($0080, Dseg);

  Write(ESC, '[0m');
  NormVideo;
  ClrScr;
end.

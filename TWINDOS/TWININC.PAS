{
 =======================================================================
 (c) November 2026, X-Lent Electronics
 
 TWININC.PAS is part of TWINDOS.PAS
 To compile, place TWEININC.PAS in the same folder as TWINDOS.PAS
  
}

procedure AnsiGotoXY(X, Y: Integer);
begin
  Write(ESC, '[', Y, ';', X, 'H');
end;

procedure ClearRegs;
begin
  Regs.AX := 0;
  Regs.BX := 0;
  Regs.CX := 0;
  Regs.DX := 0;
  Regs.BP := 0;
  Regs.SI := 0;
  Regs.DI := 0;
  Regs.DS := Dseg;
  Regs.ES := Dseg;
  Regs.Flags := 0;
end;

procedure SetDTA(OffsetAddr, SegmentAddr: Integer);
begin
  ClearRegs;
  Regs.AX := $1A00;
  Regs.DS := SegmentAddr;
  Regs.DX := OffsetAddr;
  MsDos(Regs);
end;

function ReadIntDefault(Prompt: LineString; DefaultVal, MinVal, MaxVal: Integer): Integer;
var
  InputStr: string[10];
  ValNum, Code: Integer;
begin
  Write(Prompt, ' [', DefaultVal, ']: ');
  ReadLn(InputStr);
  if Length(InputStr) = 0 then
    ReadIntDefault := DefaultVal
  else
  begin
    Val(InputStr, ValNum, Code);
    if (Code <> 0) or (ValNum < MinVal) or (ValNum > MaxVal) then
      ReadIntDefault := DefaultVal
    else
      ReadIntDefault := ValNum;
  end;
end;

procedure ShowBanner;
begin
  NormVideo;
  Write(ESC, '[0;37;40m');
  ClrScr;
  WriteLn;
  WriteLn('----- *** TWIN - File Manager *** -----');
  WriteLn('|                                     |');
  WriteLn('|        (c) 2026, Ralf Kammel        |');
  WriteLn('|                                     |');
  WriteLn('|  Ported to MS-DOS for the V20-MBC   |');
  WriteLn('|          Running 8088 mode          |');
  WriteLn('|                                     |');
  WriteLn('|        by X-Lent Electronics        |');
  WriteLn('|            Version v2.0             |');
  WriteLn('|                                     |');
  WriteLn('---------------------------------------');
  WriteLn;
end;

procedure UpdateLayout;
var
  K: Integer;
begin
  if (DateMode > 0) and (ScreenCols < 80) then
    ScreenCols := 80;

  Rows := ScreenRows - 6;
  PanelWidth := ScreenCols div 2;
  InnerWidth := PanelWidth - 2;
  if InnerWidth > 64 then
    InnerWidth := 64;

  if DateMode > 0 then
  begin
    ColDate := InnerWidth - 7;
    ColSep2 := ColDate - 2;
    ColSize := ColSep2 - 9;
    ColSep1 := ColSize - 2;
  end
  else
  begin
    ColSize := InnerWidth - 8;
    ColSep1 := ColSize - 2;
    ColSep2 := 0;
    ColDate := 0;
  end;

  EmptyRowStr := '';
  for K := 1 to InnerWidth do
    EmptyRowStr := EmptyRowStr + ' ';
end;

procedure SetupScreen;
begin
  if AskSize then
  begin
    WriteLn('---------------------------------------');
    WriteLn(ESC, '[1;32m', '  TWIN File Manager - Terminal Setup', ESC, '[0m');
    WriteLn('---------------------------------------');
    ScreenCols := ReadIntDefault(' How many Columns (80..132)', 90, 80, 132);
    ScreenRows := ReadIntDefault(' How many Rows (15..60)', 40, 15, 60);
  end
  else
  begin
    ScreenRows := 40;
    ScreenCols := 90;
    Delay(3500);
  end;
  UpdateLayout;
end;

function DriveLetter(D: Integer): Char;
begin
  DriveLetter := Chr(Ord('A') + D - 1);
end;

function GetInitialDrive: Integer;
begin
  ClearRegs;
  Regs.AX := $1900;
  MsDos(Regs);
  GetInitialDrive := Lo(Regs.AX) + 1;
end;

function GetInitialPath(D: Integer): PathString;
var
  DirBuf: array[0..64] of Byte;
  I: Integer;
  Res: PathString;
begin
  for I := 0 to 64 do
    DirBuf[I] := 0;
  ClearRegs;
  Regs.AX := $4700;
  Regs.DX := D;
  Regs.DS := Seg(DirBuf);
  Regs.SI := Ofs(DirBuf);
  MsDos(Regs);
  if (Regs.Flags and 1) <> 0 then
    GetInitialPath := '\'
  else
  begin
    Res := '\';
    I := 0;
    while (I <= 64) and (DirBuf[I] <> 0) do
    begin
      Res := Res + Chr(DirBuf[I]);
      I := I + 1;
    end;
    GetInitialPath := Res;
  end;
end;

function MakeFullSpec(P: Integer; Name: FileName): PathString;
begin
  if CurrentPath[P] = '\' then
    MakeFullSpec := DriveLetter(DriveNo[P]) + ':\' + Name
  else
    MakeFullSpec := DriveLetter(DriveNo[P]) + ':' + CurrentPath[P] + '\' + Name;
end;

function ExtractDTAName: FileName;
var
  I: Integer;
  Res: FileName;
begin
  Res := '';
  I := 30;
  while (I <= 42) and (DTA[I] <> 0) do
  begin
    Res := Res + Chr(DTA[I]);
    I := I + 1;
  end;
  ExtractDTAName := Res;
end;

function ExtractDTASizeKB: Integer;
var
  LowWord, HighWord: Real;
  TotalBytes, SizeKB: Real;
begin
  LowWord := DTA[26] + DTA[27] * 256.0;
  HighWord := DTA[28] + DTA[29] * 256.0;
  TotalBytes := HighWord * 65536.0 + LowWord;
  if TotalBytes = 0.0 then
    ExtractDTASizeKB := 0
  else
  begin
    SizeKB := TotalBytes / 1024.0;
    if (SizeKB > 0.0) and (SizeKB < 1.0) then
      ExtractDTASizeKB := 1
    else if SizeKB > 32767.0 then
      ExtractDTASizeKB := -1
    else
      ExtractDTASizeKB := Round(SizeKB);
  end;
end;

function ExtractDTADate: Integer;
begin
  ExtractDTADate := DTA[24] + (DTA[25] shl 8);
end;

function FormatDosDate(DosDate: Integer): FreeString;
var
  Day, Month, Year: Integer;
  DayStr, MonthStr, YearStr: string[2];
begin
  if DosDate = 0 then
    FormatDosDate := '--------'
  else
  begin
    Day := DosDate and $1F;
    Month := (DosDate shr 5) and $0F;
    Year := ((DosDate shr 9) and $7F) + 80;
    if Year >= 100 then
      Year := Year - 100;

    Str(Day, DayStr);
    if Day < 10 then
      DayStr := '0' + DayStr;

    Str(Month, MonthStr);
    if Month < 10 then
      MonthStr := '0' + MonthStr;

    Str(Year, YearStr);
    if Year < 10 then
      YearStr := '0' + YearStr;

    if DateMode = 2 then
      FormatDosDate := YearStr + '-' + MonthStr + '-' + DayStr
    else
      FormatDosDate := DayStr + '-' + MonthStr + '-' + YearStr;
  end;
end;

procedure SortEntries(P: Integer);
var
  I, J, TmpSize, TmpDate, StartIdx: Integer;
  TmpName: FileName;
  TmpDir, SwapIt: Boolean;
begin
  StartIdx := 1;
  if (FileCount[P] >= 1) and IsDir[P, 1] and (Files[P, 1] = '..') then
    StartIdx := 2;

  for I := StartIdx to FileCount[P] - 1 do
    for J := I + 1 to FileCount[P] do
    begin
      SwapIt := False;
      if IsDir[P, J] and (not IsDir[P, I]) then
        SwapIt := True
      else if (IsDir[P, I] = IsDir[P, J]) and (Files[P, J] < Files[P, I]) then
        SwapIt := True;

      if SwapIt then
      begin
        TmpName := Files[P, I];
        Files[P, I] := Files[P, J];
        Files[P, J] := TmpName;

        TmpSize := FileSizes[P, I];
        FileSizes[P, I] := FileSizes[P, J];
        FileSizes[P, J] := TmpSize;

        TmpDate := FileDates[P, I];
        FileDates[P, I] := FileDates[P, J];
        FileDates[P, J] := TmpDate;

        TmpDir := IsDir[P, I];
        IsDir[P, I] := IsDir[P, J];
        IsDir[P, J] := TmpDir;
      end;
    end;
end;

procedure UpdateFreeSpace(P: Integer);
var
  SecPerClus, AvailClus, BytesPerSec: Real;
  FreeKB: Real;
  Res: FreeString;
begin
  Res := '';
  ClearRegs;
  Regs.AX := $3600;
  Regs.DX := DriveNo[P];
  MsDos(Regs);
  if Regs.AX <> -1 then
  begin
    SecPerClus := Regs.AX;
    if SecPerClus < 0 then SecPerClus := SecPerClus + 65536.0;
    AvailClus := Regs.BX;
    if AvailClus < 0 then AvailClus := AvailClus + 65536.0;
    BytesPerSec := Regs.CX;
    if BytesPerSec < 0 then BytesPerSec := BytesPerSec + 65536.0;

    FreeKB := (SecPerClus * AvailClus * BytesPerSec) / 1024.0;
    Str(FreeKB:7:0, Res);
    while (Length(Res) > 0) and (Res[1] = ' ') do
      Res := Copy(Res, 2, Length(Res) - 1);
  end
  else
    Res := 'n/a';
  FreeSpaceText[P] := Res;
end;

procedure LoadDirectory(P: Integer);
var
  Carry: Boolean;
  EntryName: FileName;
  Pattern: PathString;
  K: Integer;
  Attr: Byte;
begin
  FileCount[P] := 0;
  Truncated[P] := False;

  if Length(CurrentPath[P]) > 1 then
  begin
    FileCount[P] := 1;
    Files[P, 1] := '..';
    FileSizes[P, 1] := 0;
    FileDates[P, 1] := 0;
    IsDir[P, 1] := True;
  end;

  Pattern := MakeFullSpec(P, '*.*');
  for K := 1 to Length(Pattern) do
    SearchPath[K - 1] := Pattern[K];
  SearchPath[Length(Pattern)] := #0;

  SetDTA(Ofs(DTA), Seg(DTA));

  ClearRegs;
  Regs.AX := $4E00;
  Regs.CX := $0017; { Normal, Read-Only, Hidden, System, Directory }
  Regs.DS := Seg(SearchPath);
  Regs.DX := Ofs(SearchPath);
  MsDos(Regs);
  Carry := (Regs.Flags and 1) <> 0;

  while (not Carry) and (FileCount[P] < MaxFiles) do
  begin
    Attr := DTA[21];
    { Filter out Volume Labels ($08) }
    if (Attr and $08) = 0 then
    begin
      EntryName := ExtractDTAName;
      if (EntryName <> '.') and (EntryName <> '..') then
      begin
        FileCount[P] := FileCount[P] + 1;
        Files[P, FileCount[P]] := EntryName;
        IsDir[P, FileCount[P]] := (Attr and $10) <> 0;
        FileDates[P, FileCount[P]] := ExtractDTADate;
        if IsDir[P, FileCount[P]] then
          FileSizes[P, FileCount[P]] := 0
        else
          FileSizes[P, FileCount[P]] := ExtractDTASizeKB;
      end;
    end;

    ClearRegs;
    Regs.AX := $4F00;
    MsDos(Regs);
    Carry := (Regs.Flags and 1) <> 0;
  end;

  if (FileCount[P] = MaxFiles) and (not Carry) then
    Truncated[P] := True;

  if FileCount[P] > 1 then
    SortEntries(P);

  if FileCount[P] = 0 then
  begin
    Selected[P] := 0;
    FirstLine[P] := 1;
  end
  else
  begin
    if Selected[P] < 1 then
      Selected[P] := 1;
    if Selected[P] > FileCount[P] then
      Selected[P] := FileCount[P];
    FirstLine[P] := 1;
  end;

  UpdateFreeSpace(P);
end;

procedure EnsureVisible(P: Integer);
var
  MaxFirst: Integer;
begin
  if FileCount[P] = 0 then
  begin
    FirstLine[P] := 1;
    Selected[P] := 0;
  end
  else
  begin
    if Selected[P] < 1 then
      Selected[P] := 1;
    if Selected[P] > FileCount[P] then
      Selected[P] := FileCount[P];
    if Selected[P] < FirstLine[P] then
      FirstLine[P] := Selected[P];
    if Selected[P] >= FirstLine[P] + Rows then
      FirstLine[P] := Selected[P] - Rows + 1;
    MaxFirst := FileCount[P] - Rows + 1;
    if MaxFirst < 1 then
      MaxFirst := 1;
    if FirstLine[P] > MaxFirst then
      FirstLine[P] := MaxFirst;
  end;
end;

procedure DrawBorderLine(X, Y: Integer; Title: LineString);
var
  K, SideLeft, SideRight: Integer;
  LineBuf: LineString;
begin
  AnsiGotoXY(X, Y);
  if Length(Title) = 0 then
  begin
    LineBuf := '+';
    for K := 1 to InnerWidth do
      LineBuf := LineBuf + '=';
    LineBuf := LineBuf + '+';
    Write(LineBuf);
  end
  else
  begin
    SideLeft := (InnerWidth - Length(Title)) div 2;
    SideRight := InnerWidth - Length(Title) - SideLeft;
    LineBuf := '+';
    for K := 1 to SideLeft do
      LineBuf := LineBuf + '=';
    Write(LineBuf, ESC, '[1;37;44m', Title, ESC, '[22;37;44m');
    LineBuf := '';
    for K := 1 to SideRight do
      LineBuf := LineBuf + '=';
    LineBuf := LineBuf + '+';
    Write(LineBuf);
  end;
end;

procedure BuildRowText(P, N: Integer; var RowText: LineString);
var
  K: Integer;
  NameText: FileName;
  SizeText: string[8];
  DateText: FreeString;
  FreeText: FreeString;
begin
  RowText := EmptyRowStr;
  RowText[ColSep1] := '|';
  if DateMode > 0 then
    RowText[ColSep2] := '|';
  NameText := Files[P, N];
  for K := 1 to Length(NameText) do
    RowText[K] := NameText[K];
  if IsDir[P, N] then
    SizeText := '   <DIR>'
  else if FileSizes[P, N] < 0 then
    SizeText := '>32767KB'
  else
  begin
    Str(FileSizes[P, N]:5, FreeText);
    SizeText := Copy(FreeText, 1, 5) + ' KB';
  end;
  for K := 1 to 8 do
    RowText[ColSize + K - 1] := SizeText[K];

  if DateMode > 0 then
  begin
    DateText := FormatDosDate(FileDates[P, N]);
    for K := 1 to 8 do
      RowText[ColDate + K - 1] := DateText[K];
  end;
end;

procedure DrawPanelHeader(P: Integer);
var
  X, K, MaxPathLen, RealItems: Integer;
  HeaderStr, DispPath: LineString;
  CountStr: string[6];
begin
  if P = 1 then
    X := 1
  else
    X := PanelWidth + 1;
  AnsiGotoXY(X + 1, 2);
  if P = Active then
    Write(ESC, '[1;37;42m')
  else
    Write(ESC, '[1;37;43m');

  if P = Active then
    HeaderStr := '>'
  else
    HeaderStr := ' ';

  RealItems := FileCount[P];
  if (RealItems > 0) and IsDir[P, 1] and (Files[P, 1] = '..') then
    RealItems := RealItems - 1;

  Str(RealItems, CountStr);
  DispPath := DriveLetter(DriveNo[P]) + ':' + CurrentPath[P];
  MaxPathLen := InnerWidth - Length(CountStr) - Length(FreeSpaceText[P]) - 9;
  if MaxPathLen < 2 then
    MaxPathLen := 2;
  if Length(DispPath) > MaxPathLen then
  begin
    if MaxPathLen > 4 then
      DispPath := Copy(DispPath, 1, 2) + '..' + Copy(DispPath, Length(DispPath) - MaxPathLen + 5, MaxPathLen - 4)
    else
      DispPath := Copy(DispPath, 1, MaxPathLen);
  end;

  HeaderStr := HeaderStr + DispPath + ' (' + CountStr;
  if Truncated[P] then
    HeaderStr := HeaderStr + '+';
  HeaderStr := HeaderStr + ' | ' + FreeSpaceText[P] + 'K)';

  if Length(HeaderStr) > InnerWidth then
    HeaderStr := Copy(HeaderStr, 1, InnerWidth)
  else
    for K := Length(HeaderStr) + 1 to InnerWidth do
      HeaderStr := HeaderStr + ' ';

  Write(HeaderStr, ESC, '[22;37;44m');
end;

procedure DrawPanelFiles(P: Integer);
var
  X, Y, N: Integer;
  RowText: LineString;
begin
  if P = 1 then
    X := 1
  else
    X := PanelWidth + 1;
  Write(ESC, '[1;37;44m');
  for Y := 1 to Rows do
  begin
    N := FirstLine[P] + Y - 1;
    AnsiGotoXY(X + 1, Y + 3);
    if (N <= FileCount[P]) and (N >= 1) then
    begin
      BuildRowText(P, N, RowText);
      if (P = Active) and (N = Selected[P]) then
        Write(ESC, '[7m', RowText, ESC, '[27m')
      else if IsDir[P, N] then
        Write(ESC, '[33m', RowText, ESC, '[37m')
      else
        Write(RowText);
    end
    else
      Write(EmptyRowStr);
  end;
  Write(ESC, '[22m');
end;

procedure GoParentDirectory(P: Integer);
var
  I: Integer;
  TempPath: PathString;
  OldDir: FileName;
begin
  if Length(CurrentPath[P]) > 1 then
  begin
    TempPath := CurrentPath[P];
    I := Length(TempPath);
    while (I > 1) and (TempPath[I] <> '\') do
      I := I - 1;
    OldDir := Copy(TempPath, I + 1, Length(TempPath) - I);
    if I = 1 then
      CurrentPath[P] := '\'
    else
      CurrentPath[P] := Copy(TempPath, 1, I - 1);

    Selected[P] := 1;
    LoadDirectory(P);
    for I := 1 to FileCount[P] do
      if IsDir[P, I] and (Files[P, I] = OldDir) then
        Selected[P] := I;
    EnsureVisible(P);
    DrawPanelHeader(P);
    DrawPanelFiles(P);
  end;
end;

procedure EnterDirectory(P: Integer);
var
  TargetDir: FileName;
begin
  if FileCount[P] = 0 then
  begin
    if Length(CurrentPath[P]) > 1 then
      GoParentDirectory(P);
  end
  else if IsDir[P, Selected[P]] then
  begin
    TargetDir := Files[P, Selected[P]];
    if TargetDir = '..' then
      GoParentDirectory(P)
    else
    begin
      if Length(CurrentPath[P]) + Length(TargetDir) + 1 <= 63 then
      begin
        if CurrentPath[P] = '\' then
          CurrentPath[P] := '\' + TargetDir
        else
          CurrentPath[P] := CurrentPath[P] + '\' + TargetDir;
        Selected[P] := 1;
        LoadDirectory(P);
        DrawPanelHeader(P);
        DrawPanelFiles(P);
      end;
    end;
  end;
end;

procedure DrawPanel(P: Integer);
var
  X, Y: Integer;
  RowText, EmptyFrame: LineString;
begin
  if P = 1 then
    X := 1
  else
    X := PanelWidth + 1;
  Write(ESC, '[0;37;44m');
  if P = 1 then
    DrawBorderLine(X, 1, ' TWIN v2.0 ')
  else
    DrawBorderLine(X, 1, ' V20-MBC MS-DOS ');

  EmptyFrame := '|' + EmptyRowStr + '|';
  for Y := 2 to ScreenRows - 3 do
  begin
    AnsiGotoXY(X, Y);
    Write(EmptyFrame);
  end;
  DrawBorderLine(X, ScreenRows - 2, '');

  DrawPanelHeader(P);

  AnsiGotoXY(X + 1, 3);
  RowText := EmptyRowStr;
  RowText[1] := 'N';
  RowText[2] := 'a';
  RowText[3] := 'm';
  RowText[4] := 'e';
  RowText[ColSep1] := '|';
  RowText[ColSize] := 'S';
  RowText[ColSize + 1] := 'i';
  RowText[ColSize + 2] := 'z';
  RowText[ColSize + 3] := 'e';
  if DateMode > 0 then
  begin
    RowText[ColSep2] := '|';
    RowText[ColDate] := 'D';
    RowText[ColDate + 1] := 'a';
    RowText[ColDate + 2] := 't';
    RowText[ColDate + 3] := 'e';
  end;
  Write(ESC, '[1;33;44m', RowText, ESC, '[22;37;44m');
  DrawPanelFiles(P);
end;

procedure DrawCommandLine;
begin
  AnsiGotoXY(1, ScreenRows);
  Write(ESC, '[0;30;47m');
  Write('Arrows | ');
  Write(ESC, '[1;4m', 'C', ESC, '[22;24m', 'opy | ');
  Write(ESC, '[1;4m', 'D', ESC, '[22;24m', 'el | ');
  Write(ESC, '[1;4m', 'R', ESC, '[22;24m', 'en | ');
  Write(ESC, '[1;4m', 'S', ESC, '[22;24m', 'how | ');
  Write(ESC, '[1;4m', 'M', ESC, '[22;24m', 'kdir | ');
  Write(ESC, '[1;4m', 'L', ESC, '[22;24m', 'og Drive | ');
  Write('Da', ESC, '[1;4m', 't', ESC, '[22;24m', 'e | ');
{  Write(ESC, '[1;4m', 'T', ESC, '[22;24m', 'ime | ');
}
  Write(ESC, '[1;4m', 'H', ESC, '[22;24m', 'elp | ');
  Write(ESC, '[1;4m', 'Q', ESC, '[22;24m', 'uit');
  ClrEol;
  Write(ESC, '[0;37;40m');
end;

procedure DrawScreen;
begin
  NormVideo;
  Write(ESC, '[0;37;44m');
  ClrScr;
  AnsiGotoXY(1, ScreenRows - 1);
  Write(ESC, '[0;37;40m', StatusText);
  ClrEol;
  DrawCommandLine;
  DrawPanel(1);
  DrawPanel(2);
end;

procedure DrawFileRow(P, N: Integer);
var
  X, Y: Integer;
  RowText: LineString;
begin
  if (N >= FirstLine[P]) and (N < FirstLine[P] + Rows) then
  begin
    if P = 1 then
      X := 1
    else
      X := PanelWidth + 1;
    Y := N - FirstLine[P] + 4;
    AnsiGotoXY(X + 1, Y);
    if (N >= 1) and (N <= FileCount[P]) then
    begin
      BuildRowText(P, N, RowText);
      if (P = Active) and (N = Selected[P]) then
        Write(ESC, '[1;37;44;7m', RowText, ESC, '[22;27m')
      else if IsDir[P, N] then
        Write(ESC, '[1;33;44m', RowText, ESC, '[22;37m')
      else
        Write(ESC, '[1;37;44m', RowText, ESC, '[22m');
    end
    else
      Write(ESC, '[0;37;44m', EmptyRowStr);
  end;
end;

procedure MoveSelection(P, Direction: Integer);
var
  OldSelected, OldFirst: Integer;
begin
  OldSelected := Selected[P];
  OldFirst := FirstLine[P];
  if FileCount[P] > 0 then
  begin
    if Selected[P] = 0 then
      Selected[P] := 1
    else
      Selected[P] := Selected[P] + Direction;
    if Selected[P] < 1 then
      Selected[P] := 1;
    if Selected[P] > FileCount[P] then
      Selected[P] := FileCount[P];
    EnsureVisible(P);
    if FirstLine[P] <> OldFirst then
      DrawPanelFiles(P)
    else if Selected[P] <> OldSelected then
    begin
      if OldSelected > 0 then
        DrawFileRow(P, OldSelected);
      DrawFileRow(P, Selected[P]);
    end;
  end;
  AnsiGotoXY(1, ScreenRows - 1);
  Write(ESC, '[0;37;40m');
  ClrEol;
end;

procedure SetStatus(Msg: LineString);
begin
  StatusText := Msg;
  AnsiGotoXY(1, ScreenRows - 1);
  Write(ESC, '[0;37;40m', StatusText);
  ClrEol;
end;

procedure ToggleDateMode;
begin
  DateMode := (DateMode + 1) mod 3;
  UpdateLayout;
  if DateMode = 0 then
    StatusText := 'Date column hidden.'
  else if DateMode = 1 then
    StatusText := 'Date format: DD-MM-YY'
  else
    StatusText := 'Date format: YY-MM-DD';
  DrawScreen;
end;

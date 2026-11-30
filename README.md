## TWINV20, TWINC22 & TWINDOS - V20-MBC File Managers

`TWINV20.CMD`, `TWINC22.COM`, and `TWINDOS.COM` are two-panel file managers for the V20-MBC running CP/M-86 v1.1, CP/M 2.2, or MS-DOS v2.11. Their layout and keyboard-driven workflow are inspired by the classic Norton Commander file manager.

## Remarks

The `TWINV20` application is written in Borland Turbo Pascal 3.00B for CP/M-86 v1.1, with the V20-MBC running in 8086 mode. The `TWINC22` application is written in Digital Research Pascal/MT+ (80) v5.6.1 for CP/M 2.2, with the V20-MBC running in 8080 mode. The `TWINDOS` application is written in Borland Turbo Pascal v3.00B for MS-DOS v2.11, with the V20-MBC running in 8088 mode. All three applications feature a two-panel interface to browse drives and perform common file operations without leaving the program.

## Main screen

The screens for all versions are designed for Tera Term with terminal settings of 90 columns by 40 rows (90 x 40). However, you can use the `/S` parameter at startup to specify different values for the number of columns and rows. `TWINV20`, `TWINC22`, and `TWINDOS` have been developed to provide an optimal view when using terminal settings from 80 x 24 up to 132 x 43.

- The left and right panels show the contents of two drives.
- At startup, the panels show drives `A:` and `B:`.
- The panel heading shows the drive letter (and current path in `TWINDOS`) along with the number of files.
- File names appear on the left of each row. File sizes appear on the right, in KB rounded to whole numbers.
- The selected file is highlighted. The active panel is identified by an arrow (`>`) in its heading.
- The command bar at the bottom lists the available keyboard commands.
- Status messages appear on the last line above the command bar.

`TWINDOS` has an extra feature to display the file date.

The panels use different heading colors to distinguish the active panel from the inactive one. The file lists use a blue background with bold white text, and the selected file name is shown in inverse video. The interface uses ANSI/VT escape sequences for colors and highlighting.

<p align="center">
<img src="TWINV20/Images/TWINV20_MAIN.jpg" width="385" />
<img src="TWINC22/Images/TWINC22_MAIN.jpg" width="385" />
<img src="TWINDOS/Images/TWINDOS_MAIN.jpg" width="385" />
</p>

## Keyboard commands

### TWINV20, TWINC22, and TWINDOS generic commands

- `Arrows Moves`: Up / Down arrows move the highlight through the active panel's file list. The list scrolls up or down when the selection reaches the visible panel edge.
- `TAB Panel`: Makes the other panel active (_not in `TWINDOS`_).
- `Copy`: Copies the selected file to the same drive-independent filename on the other panel's drive.
- `Del`: Asks for confirmation, then deletes the selected file from the active drive.
- `Ren(ame)`: Prompts for a new 8.3 filename, such as `NOTES.TXT`.
- `Show`: Opens the selected non-`.COM`/`.CMD` file in the text viewer.
- `Log Drive`: Prompts for a drive letter from `A:` to `P:` and reloads the active panel. Press `ESC` to cancel.
- `Help`: Shows the Help screen.
- `Quit`: Leaves TWIN and returns to CP/M-86, CP/M 2.2, or MS-DOS v2.11.

The arrow keys are read as ANSI/VT escape sequences.  
Their behavior therefore depends on the terminal sending the expected cursor-key sequences.

### TWINDOS additional commands

- `Arrows`: Left arrow selects the left panel; Right arrow selects the right panel.
- `Ren`: Prompts for a new 8.3 file or directory name.
- `Mkdir`: Creates a directory on the active drive (8.3 format).
- `Date`: Toggles the file date column between hidden, `DD-MM-YY`, and `YY-MM-DD` (activated with the `T` key).
- `Backspace`: Jumps back to the parent directory (`Backspace` is not listed on the command bar).

## Usage

At startup, you can use the `/S` (or `/s`) switch (`TWINV20.CMD /S`, `TWINC22.COM /S`, or `TWINDOS.COM /S`) to enter the terminal columns and rows. By default, the setting is 90 x 40.

<p align="center">
<img src="TWINV20/Images/TWINV20_START.jpg" width="375" />
<img src="TWINC22/Images/TWINC22_START.jpg" width="375" />
<img src="TWINDOS/Images/TWINDOS_START.jpg" width="375" />
</p>

## File lists

Each panel displays up to 240 file names. The file names use the standard 8.3 format: up to eight characters for the name and three for the extension, separated by a period.

Under CP/M-86 v1.1 and CP/M 2.2, the size shown for each file is calculated from its CP/M directory entries. When a file uses multiple extents, TWIN combines those entries into one row. Because CP/M directory records describe files in 128-byte records, the displayed size is an estimate rounded to whole KB. Under MS-DOS v2.11, `TWINDOS` calculates the size in whole KB from the exact byte size reported by DOS.

`TWINV20` and `TWINC22` use a flat CP/M directory structure; they do not provide subdirectory navigation. `TWINDOS`, by contrast, displays subdirectories (`<DIR>`) and allows you to enter them. Simply select the subdirectory and press `Enter`. With `Backspace`, you jump back to the parent directory.

## Text viewer

Press `S` to display the selected file as text. `.COM`, `.CMD`, or tokenized files (like `.BAS`) are not supported by the viewer. The viewer shows one page at a time and waits for a key when the screen is full. Press `Q` or `ESC` at the page prompt to leave the viewer. At the EOF (end of file), you have to press a key to return to the TWIN main screen.

The viewer is intended for text files. Non-printing control characters may appear as dots or spaces.

<p align="center">
<img src="TWINV20/Images/TWINV20_SHOW.jpg" width="450" />
</p>

## Help

When you type `H`, the Help screen will open. On the Help screen, the various switches and commands are explained.

<p align="center">
<img src="TWINV20/Images/TWINV20_HELP.jpg" width="395" />
<img src="TWINC22/Images/TWINC22_HELP.jpg" width="388" />
<img src="TWINDOS/Images/TWINDOS_HELP.jpg" width="388" />
</p>

## Requirements

### Generic
- V20-MBC
- Tera Term or an 80 × 24 ANSI/VT-compatible terminal

### TWINV20.CMD
- CP/M-86 v1.1
- Borland Turbo Pascal 3.00B for CP/M-86 v1.1

Compile `TWINV20.PAS` as a `.CMD` file in Turbo Pascal v3.00B.

### TWINC22.COM
- CP/M 2.2
- Digital Research Pascal/MT+ (80) v5.6.1

Compile the six `TW22xxx.PAS` files as `.ERL` files and link the `.ERL` files as a `.COM` file with MTPLUS Pascal.

### TWINDOS.COM
- MS-DOS v2.11
- Borland Turbo Pascal 3.00B for MS-DOS (generic DOS)

Compile the two `TWINxxx.PAS` files into a `.COM` file in Turbo Pascal v3.00B.

## Build Environment

No modern cross-compilers or emulators were used in the making of these binaries. The source code is compiled natively on a genuine vintage V20 CPU in 8086, 8080, or 8088 mode:  
V20-MBC running the original:
- Turbo Pascal 3.00B compiler to compile `TWINV20.PAS`.
- Digital Research Pascal/MT+ (80) v5.6.1 to compile the `TW22xxx.PAS` files. Make sure that all six `.PAS` files are in the same directory.
- Turbo Pascal 3.00B (generic DOS) to compile `TWINxxx.PAS`. Make sure both `.PAS` files are in the same directory.

### MTPLUS Compiler for TWINC22

By default, the V20-MBC SD card image does not include the MTPLUS compiler from Digital Research Pascal/MT+ (80) v5.6.1. You must copy the Pascal/MT+ files to the SD card before you can start compiling. The first empty drive on the SD card is `F:` (`DS0N05.DSK`). You can use the Windows tool `CpmtoolsGUI.exe` to copy the files onto this disk image.  
The source code of `TWINC22` consists of six `TW22xxx.PAS` files. Due to the 64 KB RAM limitation in 8080 mode, individual source files should not exceed ~325 lines of code. Otherwise, the compiler may run out of workspace memory and crash with an *Invalid opcode detected!* error. You need to compile each `TW22xxx.PAS` file into an `.ERL` object file and then link all `.ERL` object files together to create the final `.COM` executable. During linking, the `FPREALS.ERL` and `PASLIB.ERL` libraries must both be included with the `/S` (search) parameter.

#### How to compile
Assuming the Pascal/MT+ files are placed on drive `F:`, copy all `TW22xxx.PAS` source files to `F:` as well. You need to compile the files one by one. For example, run `MTPLUS TW22MAIN` (without the `.PAS` extension!), and repeat this for all six `.PAS` files. Once compiled, link all `.ERL` object files together using:

```text
LINKMT TWINC22=TW22MAIN,TW22MOD1,TW22MOD2,TW22OPS1,TW22OPS2,TW22OPS3,FPREALS/S,PASLIB/S
```

## History

The original idea for a Norton Commander look-alike file manager for CP/M came from Ralf Kammel, who developed TWIN for Z80-based CP/M systems (https://github.com). While TWIN works well with CP/M 3 on the Z80-MBC2, it did not work on the V20-MBC under CP/M-86, CP/M 2.2, or MS-DOS v2.11. Following a successful port to CP/M-86 v1.1 and several modifications and improvements, the next challenge was to get a version of TWIN running on the V20-MBC in 8080 mode with CP/M 2.2. The next step was to make it work with MS-DOS v2.11 as well. The final results are available here on GitHub, and the behavior of all three TWIN file managers is nearly identical and self-explanatory.

## License

These projects are licensed under the [MIT License](LICENSE) - see the `LICENSE` file for details.

## Version history

### TWINV20

**Version v1.0**: Original TWIN for Z80 CP/M-based systems.

**Version v2.0**: TWINV20 by X-Lent Electronics, November 2026, for V20-MBC.
- Ported v1.0 to CP/M-86 v1.1 for the V20-MBC in 8086 mode.
- Startup screen showing copyright info.
- Improved drawing of the panels (no complete redraws of the panels when executing a command).
- Improved file selection with Up/Down keys (no redraws of the panels, just scrolls files up or down).
- Display name in the right panel renamed to `V20-MBC`.
- Startup switch `/S` or `/s` option to enter terminal columns and rows (default setting is 90 x 40).
- Solved bug: when a file name was 12 characters long, an error ("cannot open file") occurred incorrectly; now it opens 12-character file names properly.
- `S Show`: you must press a key to return to TWIN when EOF is reached, giving you time to read the content.
- Added status message: `COM/CMD` or tokenized files cannot be displayed.
- Added `H Help` procedure: Help screen in a new window.
- Changed command-line look and feel.
- `/O` or `/o` to show date is not supported in CP/M-86 v1.1; a status line message is displayed when `/O` or `/o` is used.

**Version v2.1**:
- Removed `/O` or `/o` option (cannot be used in CP/M-86 v1.1).
- Added *Running 8086* on the Startup and Help screens.

### TWINC22

**Version v1.0**: Original TWIN for Z80 CP/M-based systems.

**Version v2.0**: TWINC22 by X-Lent Electronics, November 2026, for V20-MBC.
- Ported v2.0 to CP/M 2.2 for V20-MBC in 8080 mode with all features from `TWINV20`.

### TWINDOS

**Version v1.0**: Original TWIN for Z80 CP/M-based systems.

**Version v2.0**: TWINDOS by X-Lent Electronics, November 2026, for V20-MBC.
- Ported v2.0 to MS-DOS v2.11 for V20-MBC in 8088 mode with all features from `TWINV20` and `TWINC22`, plus additional features such as showing file dates, `Backspace` navigation, and creating/navigating subdirectories.

=======
## TWINV20 & TWINC22 - V20-MBC File Manager for CP/M-86 v1.1 & CP/M 2.2

`TWINV20.CMD` and `TWINC22.COM` are two-panel file managers for the V20-MBC running CP/M-86 v1.1 and CP/M 2.2. Their layout and keyboard-driven workflow are inspired by the classic Norton Commander file manager.

## Remarks

The `TWINV20` application is written in Borland Turbo Pascal 3.0B for CP/M-86 v1.1, with the V20-MBC running in 8086 mode. The `TWINC22` application is written in Digital Research Pascal/MT+ (80) v5.6.1 for CP/M 2.2, with the V20-MBC running in 8080 mode. Both use a two-panel interface to browse drives and perform common file operations without leaving the program.

## Main screen

The screen is designed for Tera Term with terminal settings of 90 columns by 40 rows (90 x 40).  
However, you can use the `/S` parameter at startup to specify different values for the number of columns and rows.  
`TWINV20` and `TWINC22` have been developed to provide an optimal view when using terminal settings from 80 x 24 up to 132 x 43.

- The left and right panels show the contents of two CP/M drives.
- At startup, the panels show drives `A:` and `B:`.
- The panel heading shows the drive letter and the number of files.
- File names appear on the left of each row. File sizes appear on the right, in KB rounded to whole numbers.
- The selected file is highlighted. The active panel is identified by an arrow in its heading.
- The command bar at the bottom lists the available keyboard commands.
- Status messages appear on the last line.

The panels use different heading colors to distinguish the active panel from the inactive one. The file lists use a blue background with bold white text, and the selected file name is shown in inverse video. The interface uses ANSI/VT escape sequences for colors and highlighting.

<p align="center">
<img src="TWINV20/Images/TWINV20_MAIN.jpg" width="385" />
<img src="TWINC22/Images/TWINC22_MAIN.jpg" width="385" />
</p>

## Keyboard commands

- `Arrows Moves`: Up / Down arrows move the highlight through the active panel's file list. The list scrolls when the selection reaches the visible panel edge.
- `TAB Panel`: Makes the other panel active.
- `Copy`: Copies the selected file to the same drive-independent filename on the other panel's drive.
- `Del`: Asks for confirmation, then deletes the selected file from the active drive.
- `Rename`: Prompts for a new CP/M 8.3 filename, such as `NOTES.TXT`.
- `Show`: Opens the selected non-`.COM`/`.CMD` file in the text viewer.
- `Log Drive`: Prompts for a drive letter from `A:` to `P:` and reloads the active panel. Press `ESC` to cancel.
- `Help`: Shows the Help screen.
- `Quit`: Leaves TWIN and returns to CP/M-86 or CP/M 2.2.

The arrow keys are read as ANSI/VT escape sequences.  
Their behavior therefore depends on the terminal sending the expected cursor-key sequences.

## Usage

At startup, you can use the `/S` (or `/s`) switch (`TWINV20.CMD /S` or `TWINC22.COM /S`) to enter the terminal columns and rows. By default, the setting is 90 x 40.

<p align="center">
<img src="TWINV20/Images/TWINV20_START.jpg" width="375" />
<img src="TWINC22/Images/TWINC22_START.jpg" width="375" />
</p>

## File lists

Each panel displays up to 240 file names. The file names use the CP/M 8.3 format: up to eight characters for the name and three for the extension, separated by a period.

The size shown for each file is calculated from its CP/M directory entries. When a file uses multiple extents, TWIN combines those entries into one row. Sizes are displayed in whole KB. Under CP/M-86 v1.1 and CP/M 2.2, the directory records describe the file in 128-byte records, so the displayed size is an estimate rounded to KB.

`TWINV20` and `TWINC22` use a flat CP/M directory listing; they do not provide subdirectory navigation.

## Text viewer

Press `S` to display the selected file as text. `.COM`, `.CMD`, or tokenized files (like `.BAS`) are not supported by the viewer. The viewer shows one page at a time and waits for a key when the screen is full. Press `Q` or `ESC` at the page prompt to leave the viewer. At the EOF (end of file), you have to press a key to return to the TWIN main screen.

The viewer is intended for text files. Non-printing control characters may appear as dots or spaces.

<p align="center">
<img src="TWINV20/Images/TWINV20_SHOW.jpg" width="450" />
</p>

## Help

When you type `H`, the Help screen will open. On the Help screen, the various switches and commands are explained.

<p align="center">
<img src="TWINV20/Images/TWINV20_HELP.jpg" width="395" />
<img src="TWINC22/Images/TWINC22_HELP.jpg" width="388" />
</p>

## Requirements

### TWINV20.CMD
- V20-MBC
- CP/M-86 v1.1
- Borland Turbo Pascal 3.0B for CP/M-86 v1.1
- Tera Term or an 80 × 24 ANSI/VT-compatible terminal

Compile `TWINV20.PAS` as a `.CMD` file in Turbo Pascal.

### TWINC22.COM
- V20-MBC
- CP/M 2.2
- Digital Research Pascal/MT+ (80) v5.6.1
- Tera Term or an 80 × 24 ANSI/VT-compatible terminal

Compile the `TW22xxx.PAS` files as `.ERL` files and link the `.ERL` files as a `.COM` file with MTPLUS Pascal.

## Build Environment

No modern cross-compilers or emulators were used in the making of these binaries. The source code is compiled natively on a genuine vintage V20 CPU in 8086 or 8080 mode: a V20-MBC running the original Turbo Pascal 3.0B compiler to compile `TWINV20.PAS`, or Digital Research Pascal/MT+ (80) v5.6.1 to compile the `TW22xxx.PAS` files.

### MTPLUS Compiler

By default, the V20-MBC SD card image does not include the MTPLUS compiler from Digital Research Pascal/MT+ (80) v5.6.1. You must copy the Pascal/MT+ files to the SD card before you can start compiling. The first empty drive on the SD card is `F:` (`DS0N05.DSK`). You can use the Windows tool `CpmtoolsGUI.exe` to copy the files onto this disk image.  
The source code of `TWINC22` consists of six `TW22xxx.PAS` files. Due to the 64 KB RAM limitation in 8080 mode, individual source files should not exceed ~325 lines of code. Otherwise, the compiler may run out of workspace memory and crash with an *Invalid opcode detected!* error. You need to compile each `TW22xxx.PAS` file into an `.ERL` object file and then link all `.ERL` object files together to create the final `.COM` executable. During linking, the `FPREALS.ERL` and `PASLIB.ERL` libraries must both be included with the `/S` (search) parameter.

#### How to compile
Assuming the Pascal/MT+ files are placed on drive `F:`, copy all `TW22xxx.PAS` source files to `F:` as well. You need to compile the files one by one. For example, run `MTPLUS TW22MAIN` (without the `.PAS` extension!), and repeat this for all six `.PAS` files. Once compiled, link all `.ERL` object files together using:

```text
LINKMT TWINC22=TW22MAIN,TW22MOD1,TW22MOD2,TW22OPS1,TW22OPS2,TW22OPS3,FPREALS/S,PASLIB/S
```

## History

The original idea for a Norton Commander look-alike file manager for CP/M came from Ralf Kammel, who developed TWIN for Z80-based CP/M systems (https://github.com). While TWIN works well with CP/M 3 on the Z80-MBC2, it did not work on the V20-MBC under CP/M-86 or CP/M 2.2. Following a successful port to CP/M-86 v1.1, several modifications and improvements were implemented. After that, the next challenge was to get a version of TWIN running on the V20-MBC in 8080 mode with CP/M 2.2. The final result is available here on GitHub, and the behavior of both TWIN file managers is identical.

## License

This project is licensed under the [MIT License](LICENSE) - see the `LICENSE` file for details.

## Version history

### TWINV20

**Version v1.0**: Original TWIN for Z80 CP/M-based systems.

**Version v2.0**: TWINV20 by X-Lent Electronics, November 2026, for V20-MBC.
- Ported v1.0 to CP/M-86 1.1 for the V20-MBC in 8086 mode.
- Startup screen showing copyright info.
- Improved drawing of the panels (no complete redraws of the panels when executing a command).
- Improved file selection with Up/Down keys (no redraws of the panels, just scrolls files up or down).
- Display name in the right panel renamed to `V20-MBC`.
- Startup switch `/S` or `/s` option to enter terminal columns and rows (default setting is 90 x 40).
- Solved bug: when a file name was 12 characters long, an error ("cannot open file") occurred incorrectly; now it opens 12-character file names properly.
- `S Show`: you must press a key to return to TWIN when EOF is reached, giving you time to read the content.
- Added status message: `COM/CMD` or tokenized files cannot be displayed.
- Added `H Help` procedure: Help screen in a new window.
- Changed command-line look and feel.
- `/O` or `/o` to show date is not supported in CP/M-86 v1.1; a status line message is displayed when `/O` or `/o` is used.

**Version v2.1**:
- Removed `/O` or `/o` option (cannot be used in CP/M-86 v1.1).
- Added *Running 8086* on the Startup and Help screens.

### TWINC22

**Version v1.0**: Original TWIN for Z80 CP/M-based systems.

**Version v2.0**: TWINC22 by X-Lent Electronics, November 2026, for V20-MBC.
- Ported v2.0 to CP/M 2.2 for V20-MBC in 8080 mode with all features from TWINV20.

>>>>>>> 94f57ff7b0ee6bb16aca601ab163899758e84292

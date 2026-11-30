# PETSCII Editor

A Commodore 64 program for painting PETSCII characters on the 40×25 text screen, written in 6502 assembly for [KickAssembler](http://theweb.dk/KickAssembler/).

Move the cursor with the cursor keys or a joystick, then type: every letter, symbol and SHIFT / C= graphic character is drawn into the grid at the cursor. The cursor is a flashing 8×8 sprite.

Pictures are saved to and loaded from disk (device 8) through the KERNAL ROM routines.

## Controls

| Key | Action |
|---|---|
| Cursor keys / joystick port 2 | Move the cursor one character at a time |
| Any letter, number, symbol | Paint it at the cursor and move right |
| SHIFT + key, C= + key | Paint the PETSCII graphic character |
| CTRL + 1–8, C= + 1–8 | Change the paint color |
| CTRL + 9 / CTRL + 0 | Reverse on / off |
| RETURN | Start of the next line |
| INST/DEL | Erase to the left |
| CLR/HOME | Cursor to the top-left corner |
| Joystick fire | Stamp the last character typed |
| F1 | File explorer: lists the disk; cursor up/down or the joystick pick a file, RETURN or fire loads it, RUN/STOP closes |
| F3 | Save as: type a file name, RETURN saves, RUN/STOP cancels. If the name exists, **Y** replaces the file and **N** goes back to the name |
| F7 | About window (RUN/STOP closes it) |
| RUN/STOP | Exit prompt: **Y** returns to BASIC, **N** goes back to the editor |

## Building

Requirements:

- Java and [KickAssembler](http://theweb.dk/KickAssembler/)
- [VICE](https://vice-emu.sourceforge.io/) (`x64sc` to run, `c1541` to make the disk image)
- `make`

The Makefile looks for KickAssembler at `/data/gdrive/bin/kickass/current/KickAss.jar`. Point it elsewhere with `make KICKASS=/path/to/KickAss.jar`.

| Command | Result |
|---|---|
| `make` | Assemble `build/petscii.prg` |
| `make d64` | Also write the disk image `build/petscii.d64` |
| `make run` | Load the PRG straight into VICE |
| `make rund64` | Boot the D64 in VICE with full 1541 emulation |
| `make test` | Run the scripted tests (see [Testing](#testing)) |
| `make clean` | Delete `build/` |

On a real C64 or in an emulator: `LOAD"*",8,1` then `RUN`.

### VS Code

To build from VS Code, add a task to your own `.vscode/tasks.json` that runs `make rund64` (build the D64 and boot it in VICE) or `make run`. The `.vscode` folder isn't part of the repository.

## How it works

| File | Contents |
|---|---|
| `src/main.asm` | Entry point, main loop, frame sync, exit to BASIC |
| `src/const.asm` | Hardware addresses, zero page, key codes, colors |
| `src/keyboard.asm` | Keyboard matrix scanner |
| `src/input.asm` | Key handling and the joystick |
| `src/canvas.asm` | Writing characters, PETSCII to screen-code conversion, cursor movement |
| `src/cursor.asm` | The flashing cursor sprite |
| `src/window.asm` | Reusable pop-up window module |
| `src/dialogs.asm` | Yes/No and error windows, the exit prompt, the About window |
| `src/textinput.asm` | The file name field |
| `src/disk.asm` | KERNAL disk calls: directory, drive status, SEQ write and read, scratch |
| `src/picture.asm` | Copies the canvas to and from the picture buffer |
| `src/savedlg.asm` | F3 Save as |
| `src/explorer.asm` | F1 file explorer |
| `src/tests.asm` | Key scripts for the test builds |

**Keyboard.** The editor reads the whole 64-key matrix every frame instead of using the KERNAL's scanner. The KERNAL reports only one key per scan, which delays keys during fast typing; reading the matrix directly catches every newly pressed key (full rollover). Keys are decoded with the KERNAL's own tables, and key repeat is handled by the editor.

**Windows.** `win_open` takes a descriptor: position (`$FF` centres it), size, border color, panel color and a list of text lines. It saves the characters and colors underneath, then draws a bordered panel. `win_close` restores exactly what was there. Windows stack, so one can open on top of another; they close in reverse order. The C64 has one background color for the whole screen, so the panel is drawn in reverse video: the text shows in the screen's background color on the panel color.

```asm
        lda #<my_win
        ldx #>my_win
        jsr win_open
        ...
        jsr win_close

my_win: .byte $ff, $ff          // centred
        .byte 18, 6             // width, height (border included)
        .byte YELLOW, LIGHT_GREY
        .word my_text
my_text:
        .byte 2, 2              // row, column inside the window
        .text "HELLO"
        .byte $ff               // end of line
        .byte 0                 // end of list
```

**Disk.** Everything goes through the KERNAL: `SETLFS`/`SETNAM`/`OPEN`/`CHKIN`/`CHRIN` read the directory (`"$"`, the same listing `LOAD"$",8` gives) and the drive's error channel. Pictures are written with `OPEN "NAME,S,W"` + `CHKOUT`/`CHROUT` and read with `OPEN "NAME,S,R"` + `CHKIN`/`CHRIN`. An `S0:` command deletes a file before replacing it. KERNAL messages are switched off so nothing prints over the screen. Drive errors are shown in a window with the drive's own message, e.g. `72,DISK FULL,00,00`.

### Picture file format

A picture is a SEQ (data) file of 8 blocks, so it can't be mistaken for a program in the directory: `8 "ART" SEQ`. It holds 2002 bytes:

| Offset | Size | Contents |
|---|---|---|
| 0 | 1000 | Screen codes, row by row |
| 1000 | 1000 | Colors (0–15) |
| 2000 | 1 | Border color |
| 2001 | 1 | Background color |

The explorer only loads 8-block SEQ files and checks that exactly 2002 bytes arrive, so other files give "NOT A PETSCII PICTURE".

### Memory map

| Address | Use |
|---|---|
| `$0801–` | Program |
| `$0340–$037F` | Cursor sprite data |
| `$4000–$47D1` | Picture buffer (save snapshot and load target) |
| `$5000–$6FFF` | Directory entries |
| `$C000–$CFFF` | Window save stack |
| `$22–$25`, `$F7–$FE` | Zero-page pointers |

## Testing

VICE can't press individual keys from a script, so `make test` (`tests/run_tests.sh`) assembles test variants with `-define TEST -define TEST_<NAME>`. In those, the keyboard scanner reads a scripted key matrix from `src/tests.asm` instead of the hardware. Each variant runs in VICE in warp mode with true 1541 emulation and saves a screenshot to `build/tests/<name>.png`.

| Test | Checks |
|---|---|
| keys, exit | Overlapping key presses, SHIFT and CTRL, key repeat, the exit prompt, the About window |
| field | The Save As window with a name typed |
| save | F3 writes `ART` as a SEQ file; its bytes are read back with `c1541` and checked |
| exists | Saving `ART` again shows the replace warning, and the file is unchanged |
| replace | Answering Y replaces `ART`: still one file, with the new picture |
| dir, decoy | The explorer listing, and the error for an 8-block PRG that isn't a picture |
| load | Loads a known picture, saves it again as `COPY`, and checks that the two files are identical |
| nodrive | With no drive attached, "DEVICE NOT PRESENT" |

The script prints PASS or FAIL for each byte check and lists the screenshots to look at.

## Author

cbmeeks

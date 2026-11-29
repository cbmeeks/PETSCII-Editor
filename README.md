# PETSCII Editor

A Commodore 64 program for painting PETSCII characters on the 40×25 text screen, written in 6502 assembly for [KickAssembler](http://theweb.dk/KickAssembler/).

Move the cursor with the cursor keys or a joystick, then type: every letter, symbol and SHIFT / C= graphic character is drawn into the grid at the cursor. The cursor is a flashing 8×8 sprite.

This is phase one. More features are planned.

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
| `make test` | Run the scripted keyboard test and save `build/test.png` |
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
| `src/dialogs.asm` | The exit prompt and the About window |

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

### Memory map

| Address | Use |
|---|---|
| `$0801–` | Program |
| `$0340–$037F` | Cursor sprite data |
| `$C000–$CFFF` | Window save stack |
| `$F7–$FE` | Zero-page pointers |

## Testing

VICE can't press individual keys from a script, so `make test` assembles a variant (`-define TEST`) in which the keyboard scanner reads a scripted key matrix instead of the hardware. The script in `src/keyboard.asm` covers overlapping key presses, SHIFT and CTRL, key repeat, the exit prompt and the About window. VICE runs it in warp mode and saves a screenshot to `build/test.png`.

## Author

cbmeeks

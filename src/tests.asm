// ---------------------------------------------------------------
// Scripted key presses for the TEST build (see tests/run_tests.sh).
// One scenario is chosen with -define TEST_<NAME>.
//
// Script entry: .byte frames, then 8 column bytes (1 = pressed).
// Key index = column*8 + row, as in the KERNAL decode tables.
// ---------------------------------------------------------------

.const KEY_DEL = 0
.const KEY_RETURN = 1
.const KEY_RIGHT = 2
.const KEY_F7 = 3
.const KEY_F1 = 4
.const KEY_F3 = 5
.const KEY_F5 = 6
.const KEY_DOWN = 7
.const KEY_LSHIFT = 15
.const KEY_HOME = 51
.const KEY_RSHIFT = 52
.const KEY_CTRL = 58
.const KEY_CBM = 61
.const KEY_STOP = 63

// printable keys by character, in key-index order (~ = none)
.const KEYCHARS = "~~~~~~~~3WA4ZSE~5RD6CFTX7YG8BHUV9IJ0MKON+PL-.:@,~*;~~=~/1~~2 ~Q~"
.function key(ch) {
    .for (var i = 0; i < 64; i++) {
        .if (KEYCHARS.charAt(i) == ch.charAt(0)) .return i
    }
    .error "no key for " + ch
}

// Press - hold the keys in the list for some frames
.macro Press(frames, keys) {
    .var cols = List().add(0, 0, 0, 0, 0, 0, 0, 0)
    .for (var i = 0; i < keys.size(); i++) {
        .var k = keys.get(i)
        .var c = floor(k / 8)
        .eval cols.set(c, cols.get(c) | (1 << mod(k, 8)))
    }
    .byte frames
    .for (var c = 0; c < 8; c++) .byte cols.get(c)
}
.macro Idle(frames) { Press(frames, List()) }
.macro Tap(key) {
    Press(3, List().add(key))
    Idle(3)
}
.macro TapWith(mod, key) {
    Press(3, List().add(mod, key))
    Idle(3)
}
.macro Type(text) {
    .for (var i = 0; i < text.size(); i++) {
        Tap(key(text.substring(i, i + 1)))
    }
}

test_script:
        Idle(5)

#if TEST_SAVE || TEST_EXISTS || TEST_REPLACE || TEST_NODRIVE || TEST_FIELD
// --- F3 save as -------------------------------------------------
    #if TEST_REPLACE
        TapWith(KEY_CTRL, key("6"))      // green
        Type("YO")
    #else
        TapWith(KEY_CTRL, key("3"))      // red
        Type("HI")
    #endif
        Tap(KEY_F3)
        Idle(10)
        Type("ART")
    #if !TEST_FIELD
        Tap(KEY_RETURN)
        Idle(10)
    #endif
    #if TEST_REPLACE
        Type("Y")                               // replace it
        Idle(10)
    #endif

#elif TEST_DIR || TEST_LOAD || TEST_DECOY
// --- F1 explorer ------------------------------------------------
        Tap(KEY_F1)
        Idle(10)
    #if TEST_DECOY
        Tap(KEY_DOWN)
    #endif
    #if TEST_LOAD || TEST_DECOY
        Tap(KEY_RETURN)
        Idle(10)
    #endif
    #if TEST_LOAD
        Tap(KEY_F3)                             // save it again as COPY
        Idle(10)
        Tap(KEY_DEL)                            // the field holds "PIC"
        Tap(KEY_DEL)
        Tap(KEY_DEL)
        Type("COPY")
        Tap(KEY_RETURN)
        Idle(10)
    #endif

#else
// --- keyboard, exit prompt and About window -------------------------
        Press(3, List().add(key("S")))
        Press(3, List().add(key("S"), key("A")))  // rollover
        Press(3, List().add(key("A")))
        Press(3, List().add(key("F")))
        Press(3, List().add(key("F"), key("D")))  // rollover
        Idle(3)
        TapWith(KEY_LSHIFT, key("A"))    // spade
        TapWith(KEY_CTRL, key("3"))      // red
        Tap(key("D"))
        Tap(KEY_RETURN)
        Press(30, List().add(key("X")))  // repeats
        Idle(3)
        Tap(KEY_STOP)                           // exit prompt
        Idle(7)
    #if TEST_EXIT
        Type("Y")
    #else
        Type("N")
        Type("Z")
        Tap(KEY_F7)                             // About
        Idle(7)
        #if !TEST_ABOUT
        Tap(KEY_STOP)
        Idle(7)
        Type("2")
        #endif
    #endif
#endif
        .byte 0

#Requires AutoHotkey v2.0
#ErrorStdOut "UTF-8"

; This branch is entered by scripts/Test-Ahk.ps1 -Mode Run.
if (EnvGet("AHK_TESTING") = "1") {
    try {
        RunSelfTests()
    } catch Error as err {
        FileAppend("Self-test failed: " err.Message "`n", "**")
        ExitApp(1)
    }
    ExitApp(0)
}

StartApp()

StartApp() {
    ; Register hotkeys or timers, create the GUI, or run the main workflow here.
}

RunSelfTests() {
    AssertEqual(2 + 2, 4, "basic arithmetic")
}

AssertEqual(actual, expected, message) {
    if (actual != expected)
        throw Error(message " (expected " String(expected) ", got " String(actual) ")")
}

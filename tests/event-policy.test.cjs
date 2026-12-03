const assert = require("node:assert/strict")
const { readFileSync } = require("node:fs")
const { join } = require("node:path")
const test = require("node:test")
const { runInNewContext } = require("node:vm")

const source = readFileSync(join(__dirname, "../package/contents/ui/EventPolicy.js"), "utf8")
const { Mode, buildResult, compactMode, popupModes } = runInNewContext(
    source.replace(/^\.pragma library\r?\n/, "") + "\n;({ Mode, buildResult, compactMode, popupModes })"
)

test("the compact panel prioritizes simultaneous events", () => {
    const state = {
        build: true, inhibited: true, playing: true, notification: true, keyboard: true, downloads: true
    }

    assert.equal(compactMode(state), Mode.Build)
    state.build = false
    assert.equal(compactMode(state), Mode.Media)
    state.inhibited = false
    assert.equal(compactMode(state), Mode.Notification)
    state.notification = false
    assert.equal(compactMode(state), Mode.Keyboard)
    state.keyboard = false
    assert.equal(compactMode(state), Mode.Downloads)
    state.downloads = false
    assert.equal(compactMode(state), Mode.Media)
    state.playing = false
    assert.equal(compactMode(state), Mode.Clock)
    state.inhibited = true
    assert.equal(compactMode(state), Mode.Inhibited)
})

test("the popup keeps clock and system controls available alongside active events", () => {
    const modes = (active, media, notification, downloads) => Array.from(popupModes(active, media, notification, downloads))

    assert.deepEqual(modes(Mode.Notification, true, true, true), [Mode.Clock, Mode.Media, Mode.Notification, Mode.Downloads, Mode.System])
    assert.deepEqual(modes(Mode.Media, true, true, true), [Mode.Clock, Mode.Media, Mode.Notification, Mode.Downloads, Mode.System])
    assert.deepEqual(modes(Mode.Build, true, true, false), [Mode.Build, Mode.Clock, Mode.Media, Mode.Notification, Mode.System])
    assert.deepEqual(modes(Mode.Clock, true, true, false), [Mode.Clock, Mode.Media, Mode.Notification, Mode.System])
    assert.deepEqual(modes(Mode.Clock, false, false, false), [Mode.Clock, Mode.System])
    assert.deepEqual(Array.from(popupModes(Mode.Notification, true, true, true, true)), [Mode.System])
})

test("only explicit build results from known sources produce an IDE preview", () => {
    const cases = [
        ["jetbrains-idea", "IntelliJ IDEA", "Build started", "", ""],
        ["jetbrains-idea", "IntelliJ IDEA", "Build successful", "<b>0 errors</b>", "succeeded"],
        ["jetbrains-idea-ce", "IntelliJ IDEA", "Build failed", "Compilation error", "failed"],
        ["jetbrains-idea", "IntelliJ IDEA", "Build not successful", "", "failed"],
        ["com.google.AndroidStudio", "Android Studio", "BUILD SUCCESSFUL", "", "succeeded"],
        ["", "Apache Maven", "BUILD FAILURE", "", "failed"],
        ["", "IntelliJ IDEA", "Сборка завершена успешно", "Без ошибок", "succeeded"],
        ["", "IntelliJ IDEA", "Сборка завершена неуспешно", "", "failed"],
        ["", "Chat", "A new idea for our build", "", ""],
        ["org.example.Chat", "IntelliJ IDEA", "Build successful", "", ""],
        ["jetbrains-idea", "IntelliJ IDEA", "Build successful", "Compilation failed", ""],
        ["jetbrains-idea", "IntelliJ IDEA", "Project opened successfully", "", ""]
    ]

    for (const [desktopEntry, app, title, body, expected] of cases) {
        assert.equal(buildResult(desktopEntry, app, title, body), expected, title)
    }
})

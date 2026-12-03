.pragma library

var Mode = Object.freeze({
    Clock: "clock",
    Media: "media",
    Notification: "notification",
    Keyboard: "keyboard",
    Downloads: "downloads",
    Inhibited: "inhibited",
    Build: "build",
    System: "system"
})

function compactMode(state) {
    if (state.build) return Mode.Build
    if (state.inhibited && state.playing) return Mode.Media
    if (state.notification) return Mode.Notification
    if (state.keyboard) return Mode.Keyboard
    if (state.downloads) return Mode.Downloads
    if (state.playing) return Mode.Media
    if (state.inhibited) return Mode.Inhibited
    return Mode.Clock
}

function popupModes(activeMode, hasMedia, hasNotification, hasDownloads, systemOnly = false) {
    if (systemOnly) return [Mode.System]

    const modes = [Mode.Clock]
    if (hasMedia) modes.push(Mode.Media)
    if (hasNotification) modes.push(Mode.Notification)
    if (hasDownloads) modes.push(Mode.Downloads)
    if (!modes.includes(activeMode)) modes.unshift(activeMode)
    modes.push(Mode.System)
    return modes
}

function buildResult(desktopEntry, applicationName, summary, body) {
    const source = (desktopEntry || applicationName || "").trim().toLowerCase()
    const ide = /^(?:(?:com\.)?jetbrains[. -](?:idea|intellij(?:idea)?|studio)|intellij(?:[ -]idea)?|idea|(?:com\.google\.)?android[ -]?studio|gradle|(?:apache[ -])?maven)(?:[ -](?:ce|ue|community(?: edition)?|ultimate(?: edition)?|preview|beta|canary|eap))?(?:\.desktop)?$/
    if (!ide.test(source)) return ""

    const text = (summary + " " + body).replace(/<[^>]*>/g, " ").toLowerCase()
    if (!/\b(?:build|compil\w*|artifact|jar)\b|сборк|компиляц/.test(text)) return ""

    const resultText = text
        .replace(/\b(?:(?:no|0)\s+|without\s+)errors?\b|без\s+ошибок/g, "")
        .replace(/\bnot\s+(?:successful|a success)\b|не\s*успеш[а-яё]*/g, " failed ")
    const failed = /\b(?:fail(?:ed|ure)?|unsuccessful|errors?)\b|ошиб|не\s+удал|неудач/.test(resultText)
    const succeeded = /\b(?:success(?:ful(?:ly)?)?|succeeded)\b|успеш/.test(resultText)
    if (failed === succeeded) return ""
    return failed ? "failed" : "succeeded"
}

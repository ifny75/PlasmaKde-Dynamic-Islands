const assert = require("node:assert/strict")
const { readFileSync } = require("node:fs")
const { join } = require("node:path")
const test = require("node:test")
const { runInNewContext } = require("node:vm")

const source = readFileSync(join(__dirname, "../package/contents/ui/QuickSettingsPolicy.js"), "utf8")
const { orderedKeys, moveBeforeOrAfter } = runInNewContext(
    source.replace(/^\.pragma library\r?\n/, "") + "\n;({ orderedKeys, moveBeforeOrAfter })"
)

test("saved tile order keeps known tiles and adds missing ones", () => {
    const keys = ["load", "wifi", "bluetooth", "brightness", "volume", "media", "notifications"]
    assert.deepEqual(
        Array.from(orderedKeys("volume,wifi,old,volume", keys)),
        ["volume", "wifi", "load", "bluetooth", "brightness", "media", "notifications"]
    )
    assert.deepEqual(Array.from(orderedKeys("", keys)), keys)
})

test("tile moves work in both directions and ignore invalid drops", () => {
    const order = ["wifi", "bluetooth", "volume", "brightness"]
    assert.deepEqual(Array.from(moveBeforeOrAfter(order, "wifi", "volume")), ["bluetooth", "volume", "wifi", "brightness"])
    assert.deepEqual(Array.from(moveBeforeOrAfter(order, "brightness", "wifi")), ["brightness", "wifi", "bluetooth", "volume"])
    assert.equal(moveBeforeOrAfter(order, "wifi", ""), order)
    assert.equal(moveBeforeOrAfter(order, "wifi", "wifi"), order)
})

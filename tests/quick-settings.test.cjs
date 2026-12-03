const assert = require("node:assert/strict")
const { readFileSync } = require("node:fs")
const { join } = require("node:path")
const test = require("node:test")
const { runInNewContext } = require("node:vm")

const source = readFileSync(join(__dirname, "../package/contents/ui/QuickSettingsPolicy.js"), "utf8")
const { orderedKeys, readPlacements, tileLayout } = runInNewContext(
    source.replace(/^\.pragma library\r?\n/, "") + "\n;({ orderedKeys, readPlacements, tileLayout })"
)

const definitions = {
    load: { width: 2, height: 2, minHeight: 2 },
    wifi: { width: 2, height: 1, minHeight: 1 },
    bluetooth: { width: 2, height: 1, minHeight: 1 },
    media: { width: 4, height: 3, minHeight: 2 }
}
const keys = Object.keys(definitions)
const placement = (column, row, width, height) => ({ column, row, width, height })
const plain = value => JSON.parse(JSON.stringify(value))

test("saved tile order keeps known tiles and adds missing ones", () => {
    assert.deepEqual(Array.from(orderedKeys("wifi,old,wifi", keys)), ["wifi", "load", "bluetooth", "media"])
    assert.deepEqual(Array.from(orderedKeys("", keys)), keys)
})

test("default layout stacks the smaller radio tiles and gives music the full row", () => {
    assert.deepEqual(plain(tileLayout(keys, definitions, {}, 4)), {
        load: placement(0, 0, 2, 2),
        wifi: placement(2, 0, 2, 1),
        bluetooth: placement(2, 1, 2, 1),
        media: placement(0, 2, 4, 3)
    })
})

test("a tile can occupy free space without closing gaps or moving its neighbors", () => {
    const saved = plain(tileLayout(keys, definitions, {}, 4))
    saved.bluetooth = placement(1, 8, 2, 1)
    const result = plain(tileLayout(keys, definitions, saved, 4, "bluetooth"))
    assert.deepEqual(result, saved)
})

test("a resized tile keeps its chosen location and displaces only overlapping tiles", () => {
    const saved = plain(tileLayout(keys, definitions, {}, 4))
    saved.load = placement(0, 0, 3, 2)
    const result = plain(tileLayout(keys, definitions, saved, 4, "load"))
    assert.deepEqual(result.load, saved.load)
    assert.deepEqual(result.media, saved.media)
    assert.deepEqual(result.wifi, placement(0, 5, 2, 1))
    assert.deepEqual(result.bluetooth, placement(2, 5, 2, 1))
})

test("invalid saved geometry is bounded and malformed storage falls back to defaults", () => {
    assert.deepEqual(plain(readPlacements("garbage")), {})
    assert.deepEqual(plain(readPlacements("[]")), {})
    const layout = tileLayout(["media"], definitions, { media: { column: 25, row: -4, width: 25, height: 0 } }, 4)
    assert.deepEqual(plain(layout.media), placement(0, 0, 4, 2))
})

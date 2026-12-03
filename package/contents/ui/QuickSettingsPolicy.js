.pragma library

function orderedKeys(saved, keys) {
    const savedKeys = saved.split(",")
    const order = []
    for (const key of savedKeys.concat(keys)) {
        if (keys.includes(key) && !order.includes(key)) order.push(key)
    }
    return order
}

var maxPositionRow = 40
var maxTileHeight = 7

function readPlacements(value) {
    try {
        const parsed = JSON.parse(value)
        return parsed && typeof parsed === "object" && !Array.isArray(parsed) ? parsed : {}
    } catch (error) {
        return {}
    }
}

function bounded(value, fallback, min, max) {
    return Math.max(min, Math.min(max, Number.isFinite(value) ? Math.round(value) : fallback))
}

function tileSize(definition, saved, columns) {
    return {
        width: bounded(saved?.width, definition.width, Math.min(2, columns), columns),
        height: bounded(saved?.height, definition.height, definition.minHeight, maxTileHeight)
    }
}

function tileLayout(keys, definitions, saved, columns, priorityKey) {
    const layout = {}
    const occupied = []

    function fits(tile) {
        for (let row = tile.row; row < tile.row + tile.height; ++row) {
            for (let column = tile.column; column < tile.column + tile.width; ++column) {
                if (occupied[row]?.[column]) return false
            }
        }
        return true
    }

    function place(key, tile) {
        layout[key] = tile
        for (let row = tile.row; row < tile.row + tile.height; ++row) {
            if (!occupied[row]) occupied[row] = []
            for (let column = tile.column; column < tile.column + tile.width; ++column) {
                occupied[row][column] = true
            }
        }
    }

    const sizes = {}
    for (const key of keys) sizes[key] = tileSize(definitions[key], saved[key], columns)
    // Reserve explicitly placed tiles first, giving the current drag or resize priority.
    const reservationOrder = keys.includes(priorityKey)
        ? [priorityKey].concat(keys.filter(key => key !== priorityKey)) : keys
    for (const key of reservationOrder) {
        const previous = saved[key]
        if (!Number.isFinite(previous?.column) || !Number.isFinite(previous?.row)) continue
        const tile = {
            width: sizes[key].width,
            height: sizes[key].height,
            column: bounded(previous.column, 0, 0, columns - sizes[key].width),
            row: bounded(previous.row, 0, 0, maxPositionRow)
        }
        if (fits(tile)) place(key, tile)
    }

    for (const key of keys) {
        if (layout[key]) continue
        const tile = Object.assign({ column: 0, row: 0 }, sizes[key])
        while (!fits(tile)) {
            tile.column++
            if (tile.column + tile.width > columns) {
                tile.row++
                tile.column = 0
            }
        }
        place(key, tile)
    }
    return layout
}

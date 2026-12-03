.pragma library

function orderedKeys(saved, keys) {
    const savedKeys = saved.split(",")
    const order = []
    for (const key of savedKeys.concat(keys)) {
        if (keys.includes(key) && !order.includes(key)) order.push(key)
    }
    return order
}

function moveBeforeOrAfter(order, source, target) {
    const from = order.indexOf(source)
    const to = order.indexOf(target)
    if (from < 0 || to < 0 || from === to) return order

    const result = order.slice()
    result.splice(from, 1)
    result.splice(to, 0, source)
    return result
}

.pragma library

// The items inside a page, a section or a group, in order, with every Repeat
// replaced by what it made. Whatever is not an item -- a Process, a Timer, a
// Binding -- has no `kind` and is left out, so a page can hold both.
function flat(content) {
    const out = [];
    for (const object of content) {
        if (!object || !object.kind)
            continue;
        if (object.kind === "repeat")
            out.push(...flat(object.items));
        else
            out.push(object);
    }
    return out;
}

.pragma library

// The two formats RecentGames reads that QML has no reader for: Valve's text
// KeyValues, and the SHA-256 Heroic names its cached pictures by.

// ---------------- KeyValues ------------------------------------------------
//
// The text form only (localconfig.vdf, libraryfolders.vdf, *.acf): quoted or
// bare tokens, braces for a block, `//` to the end of the line, and the
// backslash escapes Steam writes. A `[$WIN32]`-style condition after a token
// is dropped. Keys are case-insensitive in Valve's own reader and Steam does
// write the same key both ways -- "apps" and "Apps" are both in the wild --
// so `child` looks a key up without case.
//
// It never throws: a file cut short, which is what a read in the middle of
// Steam writing it gives, returns what came before the cut.

function tokens(text) {
    const out = [];
    const n = text.length;
    let i = 0;
    while (i < n) {
        const c = text[i];
        if (c === " " || c === "\t" || c === "\r" || c === "\n") {
            i++;
        } else if (c === "/" && text[i + 1] === "/") {
            while (i < n && text[i] !== "\n")
                i++;
        } else if (c === "{" || c === "}") {
            out.push(c);
            i++;
        } else if (c === "\"") {
            let value = "";
            i++;
            while (i < n && text[i] !== "\"") {
                if (text[i] === "\\" && i + 1 < n) {
                    const next = text[i + 1];
                    value += next === "n" ? "\n" : next === "t" ? "\t" : next;
                    i += 2;
                } else {
                    value += text[i++];
                }
            }
            i++;
            out.push({ s: value });
        } else if (c === "[") {
            while (i < n && text[i] !== "]")
                i++;
            i++;
        } else {
            let value = "";
            while (i < n && !" \t\r\n{}\"".includes(text[i]))
                value += text[i++];
            out.push({ s: value });
        }
    }
    return out;
}

function parse(text) {
    const list = tokens(text || "");
    const root = {};
    const stack = [root];
    let key = null;
    for (const token of list) {
        const top = stack[stack.length - 1];
        if (token === "{") {
            const block = {};
            if (key !== null)
                top[key] = block;
            stack.push(block);
            key = null;
        } else if (token === "}") {
            if (stack.length > 1)
                stack.pop();
            key = null;
        } else if (key === null) {
            key = token.s;
        } else {
            top[key] = token.s;
            key = null;
        }
    }
    return root;
}

// A key of a block, whatever its case; undefined when the block is not one.
function child(block, name) {
    if (!block || typeof block !== "object")
        return undefined;
    if (name in block)
        return block[name];
    const lower = name.toLowerCase();
    const found = Object.keys(block).find(key => key.toLowerCase() === lower);
    return found === undefined ? undefined : block[found];
}

// A path of keys, each looked up without case.
function dig(block, names) {
    let at = block;
    for (const name of names)
        at = child(at, name);
    return at;
}

// ---------------- SHA-256 --------------------------------------------------
//
// Heroic keeps every picture it has shown in images-cache/, under the
// hexadecimal SHA-256 of the URL it came from and with no extension. Qt only
// offers md5, and a process per picture to hash a string would be silly.
// Strings here are URLs, so they are encoded as UTF-8 first like Node does.

const K = [
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
];

function sha256(text) {
    const bytes = [];
    const utf8 = unescape(encodeURIComponent(text));
    for (let i = 0; i < utf8.length; i++)
        bytes.push(utf8.charCodeAt(i));
    const bits = bytes.length * 8;
    bytes.push(0x80);
    while (bytes.length % 64 !== 56)
        bytes.push(0);
    // The length as 64 bits, big-endian; nothing here comes near 2^32 bits.
    bytes.push(0, 0, 0, 0, (bits >>> 24) & 0xff, (bits >>> 16) & 0xff, (bits >>> 8) & 0xff, bits & 0xff);

    const h = [0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19];
    const w = new Array(64);
    const rotate = (x, n) => (x >>> n) | (x << (32 - n));
    for (let block = 0; block < bytes.length; block += 64) {
        for (let t = 0; t < 16; t++) {
            const at = block + t * 4;
            w[t] = (bytes[at] << 24) | (bytes[at + 1] << 16) | (bytes[at + 2] << 8) | bytes[at + 3];
        }
        for (let t = 16; t < 64; t++) {
            const s0 = rotate(w[t - 15], 7) ^ rotate(w[t - 15], 18) ^ (w[t - 15] >>> 3);
            const s1 = rotate(w[t - 2], 17) ^ rotate(w[t - 2], 19) ^ (w[t - 2] >>> 10);
            w[t] = (w[t - 16] + s0 + w[t - 7] + s1) | 0;
        }
        let [a, b, c, d, e, f, g, k] = h;
        for (let t = 0; t < 64; t++) {
            const t1 = (k + (rotate(e, 6) ^ rotate(e, 11) ^ rotate(e, 25)) + ((e & f) ^ (~e & g)) + K[t] + w[t]) | 0;
            const t2 = ((rotate(a, 2) ^ rotate(a, 13) ^ rotate(a, 22)) + ((a & b) ^ (a & c) ^ (b & c))) | 0;
            k = g;
            g = f;
            f = e;
            e = (d + t1) | 0;
            d = c;
            c = b;
            b = a;
            a = (t1 + t2) | 0;
        }
        h[0] = (h[0] + a) | 0;
        h[1] = (h[1] + b) | 0;
        h[2] = (h[2] + c) | 0;
        h[3] = (h[3] + d) | 0;
        h[4] = (h[4] + e) | 0;
        h[5] = (h[5] + f) | 0;
        h[6] = (h[6] + g) | 0;
        h[7] = (h[7] + k) | 0;
    }
    return h.map(x => (x >>> 0).toString(16).padStart(8, "0")).join("");
}

.pragma library

// Sums and unit conversions for the launcher, parsed here rather than evaluated
// as JavaScript. evaluate() returns null for anything that is not one.
//
//   12 * 7.5          2^10          sqrt(2) / 3          (4 + 5) % 4
//   3 km in mi        72 f to c     1.5 GiB in MB        90 min in h

const FUNCTIONS = {
    sqrt: Math.sqrt, cbrt: Math.cbrt, abs: Math.abs, round: Math.round,
    floor: Math.floor, ceil: Math.ceil, ln: Math.log, log: Math.log10, log2: Math.log2,
    sin: Math.sin, cos: Math.cos, tan: Math.tan, asin: Math.asin, acos: Math.acos, atan: Math.atan,
    exp: Math.exp
};
const CONSTANTS = { pi: Math.PI, "π": Math.PI, e: Math.E, tau: 2 * Math.PI };

// Each unit: dimension and size in that dimension's base unit. Temperatures
// convert through kelvin with an offset.
const UNITS = (() => {
    const u = {};
    const add = (dim, factor, names) => names.forEach(n => u[n] = { dim, factor });
    add("length", 0.001, ["mm", "millimetre", "millimetres", "millimeter", "millimeters"]);
    add("length", 0.01, ["cm", "centimetre", "centimetres", "centimeter", "centimeters"]);
    add("length", 1, ["m", "metre", "metres", "meter", "meters"]);
    add("length", 1000, ["km", "kilometre", "kilometres", "kilometer", "kilometers"]);
    add("length", 0.0254, ["in", "inch", "inches", "\""]);
    add("length", 0.3048, ["ft", "foot", "feet", "'"]);
    add("length", 0.9144, ["yd", "yard", "yards"]);
    add("length", 1609.344, ["mi", "mile", "miles"]);
    add("length", 1852, ["nmi", "nautical mile", "nautical miles"]);
    add("mass", 0.001, ["mg", "milligram", "milligrams"]);
    add("mass", 1, ["g", "gram", "grams"]);
    add("mass", 1000, ["kg", "kilogram", "kilograms", "kilo", "kilos"]);
    add("mass", 1e6, ["t", "tonne", "tonnes"]);
    add("mass", 28.349523125, ["oz", "ounce", "ounces"]);
    add("mass", 453.59237, ["lb", "lbs", "pound", "pounds"]);
    add("mass", 6350.29318, ["st", "stone", "stones"]);
    add("volume", 0.001, ["ml", "millilitre", "millilitres", "milliliter", "milliliters"]);
    add("volume", 0.01, ["cl"]);
    add("volume", 0.1, ["dl"]);
    add("volume", 1, ["l", "litre", "litres", "liter", "liters"]);
    add("volume", 3.785411784, ["gal", "gallon", "gallons"]);
    add("volume", 0.946352946, ["qt", "quart", "quarts"]);
    add("volume", 0.473176473, ["pt", "pint", "pints"]);
    add("volume", 0.0295735295625, ["floz", "fl oz"]);
    add("volume", 0.2365882365, ["cup", "cups"]);
    add("volume", 0.01478676478125, ["tbsp", "tablespoon", "tablespoons"]);
    add("volume", 0.00492892159375, ["tsp", "teaspoon", "teaspoons"]);
    add("time", 0.001, ["ms", "millisecond", "milliseconds"]);
    add("time", 1, ["s", "sec", "secs", "second", "seconds"]);
    add("time", 60, ["min", "mins", "minute", "minutes"]);
    add("time", 3600, ["h", "hr", "hrs", "hour", "hours"]);
    add("time", 86400, ["d", "day", "days"]);
    add("time", 604800, ["wk", "week", "weeks"]);
    add("time", 31557600, ["yr", "year", "years"]);
    add("data", 1, ["B", "byte", "bytes"]);
    add("data", 1e3, ["KB", "kB", "kilobyte", "kilobytes"]);
    add("data", 1e6, ["MB", "megabyte", "megabytes"]);
    add("data", 1e9, ["GB", "gigabyte", "gigabytes"]);
    add("data", 1e12, ["TB", "terabyte", "terabytes"]);
    add("data", 1024, ["KiB", "kibibyte", "kibibytes"]);
    add("data", 1048576, ["MiB", "mebibyte", "mebibytes"]);
    add("data", 1073741824, ["GiB", "gibibyte", "gibibytes"]);
    add("data", 1099511627776, ["TiB", "tebibyte", "tebibytes"]);
    add("speed", 1, ["m/s", "mps"]);
    add("speed", 1 / 3.6, ["km/h", "kmh", "kph"]);
    add("speed", 0.44704, ["mph"]);
    add("speed", 0.514444, ["kn", "knot", "knots"]);
    u["c"] = u["°c"] = u["celsius"] = { dim: "temp", factor: 1, offset: 273.15, label: "°C" };
    u["f"] = u["°f"] = u["fahrenheit"] = { dim: "temp", factor: 5 / 9, offset: 459.67 * 5 / 9, label: "°F" };
    u["k"] = u["kelvin"] = { dim: "temp", factor: 1, offset: 0, label: "K" };
    return u;
})();

function unit(name) {
    const n = name.trim();
    // Data units are case sensitive (MB and Mb differ); the rest are not.
    return UNITS[n] ?? UNITS[n.toLowerCase()] ?? null;
}

function tokenize(text) {
    const tokens = [];
    let i = 0;
    while (i < text.length) {
        const c = text[i];
        if (/\s/.test(c)) {
            i++;
        } else if (/[0-9.]/.test(c)) {
            const m = /^(\d+\.?\d*|\.\d+)(e[+-]?\d+)?/i.exec(text.slice(i));
            if (!m)
                return null;
            tokens.push({ t: "num", v: parseFloat(m[0].replace(/_/g, "")) });
            i += m[0].length;
        } else if (/[a-zπ]/i.test(c)) {
            const m = /^[a-zπ][a-z0-9]*/i.exec(text.slice(i));
            tokens.push({ t: "name", v: m[0].toLowerCase() });
            i += m[0].length;
        } else if ("+-*/^%()×÷−".includes(c)) {
            tokens.push({ t: "op", v: c === "×" ? "*" : c === "÷" ? "/" : c === "−" ? "-" : c });
            i++;
        } else {
            return null;
        }
    }
    return tokens;
}

// Recursive descent: expr = term (+|- term)*, term = power (*|/|% power)*,
// power = unary (^ power)?, unary = -unary | primary.
function parse(tokens) {
    let at = 0;
    let operations = 0;
    const peek = () => tokens[at];
    const take = v => {
        if (peek() && peek().t === "op" && peek().v === v) {
            at++;
            return true;
        }
        return false;
    };

    function expr() {
        let v = term();
        for (;;) {
            if (take("+")) { v += term(); operations++; }
            else if (take("-")) { v -= term(); operations++; }
            else return v;
        }
    }
    function term() {
        let v = power();
        for (;;) {
            if (take("*")) { v *= power(); operations++; }
            else if (take("/")) { v /= power(); operations++; }
            else if (take("%")) { v %= power(); operations++; }
            else return v;
        }
    }
    function power() {
        const base = unary();
        if (take("^")) {
            operations++;
            return Math.pow(base, power());
        }
        return base;
    }
    function unary() {
        if (take("-"))
            return -unary();
        if (take("+"))
            return unary();
        return primary();
    }
    function primary() {
        const tok = tokens[at++];
        if (!tok)
            throw new Error("end");
        if (tok.t === "num")
            return tok.v;
        if (tok.t === "op" && tok.v === "(") {
            const v = expr();
            if (!take(")"))
                throw new Error("paren");
            return v;
        }
        if (tok.t === "name" && tok.v in FUNCTIONS) {
            if (!take("("))
                throw new Error("call");
            const v = expr();
            if (!take(")"))
                throw new Error("paren");
            operations++;
            return FUNCTIONS[tok.v](v);
        }
        if (tok.t === "name" && tok.v in CONSTANTS) {
            operations++;
            return CONSTANTS[tok.v];
        }
        throw new Error("token");
    }

    const value = expr();
    if (at !== tokens.length)
        throw new Error("trailing");
    return { value, operations };
}

function number(text) {
    const tokens = tokenize(text);
    if (!tokens || tokens.length === 0)
        return null;
    try {
        return parse(tokens);
    } catch (e) {
        return null;
    }
}

// Up to `digits` significant digits, grouped in thousands for reading.
function format(value, digits = 12) {
    if (!isFinite(value))
        return null;
    const abs = Math.abs(value);
    if (abs !== 0 && (abs >= 1e15 || abs < 1e-9))
        return value.toExponential(6).replace(/\.?0+e/, "e");
    const plain = String(parseFloat(value.toPrecision(digits)));
    const [whole, frac] = plain.split(".");
    const grouped = whole.replace(/\B(?=(\d{3})+(?!\d))/g, ",");
    return frac ? grouped + "." + frac : grouped;
}

function result(value, expression, suffix, digits = 12) {
    const shown = format(value, digits);
    if (shown === null)
        return null;
    return {
        value: shown + (suffix ? " " + suffix : ""),
        copy: String(parseFloat(value.toPrecision(12))),
        expression
    };
}

function evaluate(query) {
    const q = query.trim();
    if (q.length === 0)
        return null;

    // "<amount> <unit> in|to|as <unit>"
    const conv = /^(.*?)\s*([a-z°µ"'][a-z°µ/ ]*?)\s+(?:in|to|as|into|->|→)\s+([a-z°µ"'][a-z°µ/ ]*)$/i.exec(q);
    if (conv) {
        const from = unit(conv[2]);
        const to = unit(conv[3]);
        const amount = conv[1].trim() === "" ? { value: 1 } : number(conv[1]);
        if (from && to && amount && from.dim === to.dim) {
            const base = amount.value * from.factor + (from.offset ?? 0);
            const value = (base - (to.offset ?? 0)) / to.factor;
            const name = (n, u) => u.label ?? n.trim();
            // Six figures: a conversion is a reading, not a sum.
            return result(value, format(amount.value) + " " + name(conv[2], from) + " in " + name(conv[3], to), name(conv[3], to), 6);
        }
    }

    // A lone number is not a sum worth showing.
    const sum = number(q);
    if (!sum || sum.operations === 0)
        return null;
    return result(sum.value, q.replace(/\*/g, "×").replace(/\//g, "÷").replace(/\s+/g, " "), "");
}

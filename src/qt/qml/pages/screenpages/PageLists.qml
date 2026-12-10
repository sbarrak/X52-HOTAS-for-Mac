// The screen pages as lists (pageOutline, wheelEntryRows and pageSelectionOrder in main.swift). Read them inside a
// binding that also reads App.revision, so they follow every change.
pragma Singleton
import QtQuick
import X52Native

QtObject {
    // The pages in the order the editor lists them: [page number, depth].
    function outline() {
        return X52.pages_outline().split("\n").map(l => l.split("\t").map(Number)).filter(f => f.length === 2 && !isNaN(f[0]))
    }
    function name(i) { const t = X52.page_title(i); return t === "" ? "(untitled: " + X52.page_id(i) + ")" : t }
    // Every page the left wheel reaches, built-in ones too, in its order: {token, title, hidden, builtin}.
    function wheelRows() {
        return X52.wheel_entries().split("\n").map(l => l.split("\t")).filter(f => f.length === 4)
            .map(f => ({ token: f[0], title: f[1], hidden: f[2] === "1", builtin: f[3] === "1" }))
    }
    // The value `App.pageSel` takes for a wheel row.
    function selOf(e) { return e.builtin ? "#" + e.token : e.token.slice(1) }
    // The sub-pages of a top-level page: [page number, depth].
    function subPages(topId, rows) {
        const all = rows || outline()
        const s = all.findIndex(r => X52.page_id(r[0]) === topId && r[1] === 0)
        if (s < 0) return []
        const out = []
        for (let k = s + 1; k < all.length && all[k][1] > 0; ++k) out.push(all[k])
        return out
    }
    // The ids the list shows, top to bottom, for the arrow keys.
    function selectionOrder() {
        const all = outline(), out = []
        for (const e of wheelRows()) {
            out.push(selOf(e))
            if (!e.builtin) for (const r of subPages(e.token.slice(1), all)) out.push(X52.page_id(r[0]))
        }
        return out
    }
}

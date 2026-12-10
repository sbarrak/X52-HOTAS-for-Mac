#!/usr/bin/env python3
"""Makes the Qt app's doorway to the C bridge (src/app/bridge.h) at build time.

Every `x52_name(...)` becomes a method `name(...)` of the QML object `x52`, with C strings as QString both ways, so the
QML pages call the same functions the Mac app's Swift does (x52_mode() there, x52.mode() here). Functions that take
pointers (x52_callouts) are left out.

    gen_qt_bridge.py <bridge.h> <out.h>
"""
import re
import sys


def declarations(text):
    text = re.sub(r"//[^\n]*", "", text)
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    for m in re.finditer(r"([A-Za-z_][A-Za-z0-9_ \*]*?)\b(x52_[a-z0-9_]+)\s*\(([^)]*)\)\s*;", text):
        yield " ".join(m.group(1).split()), m.group(2), " ".join(m.group(3).split())


def param(p):
    p = p.strip()
    m = re.match(r"(const char\s*\*|int|double)\s*([A-Za-z_][A-Za-z0-9_]*)$", p)
    if not m:
        return None
    kind = re.sub(r"\s+", "", m.group(1))
    return kind, m.group(2)


QT = {"constchar*": "const QString&", "int": "int", "double": "double"}


def method(ret, name, params):
    ret = ret.replace("const char *", "const char*").strip()
    plist = [] if params in ("", "void") else [param(p) for p in params.split(",")]
    if any(p is None for p in plist) or ret not in ("void", "int", "double", "const char*"):
        return None
    sig = ", ".join(f"{QT[k]} {n}" for k, n in plist)
    args = ", ".join(f"{n}.toUtf8().constData()" if k == "constchar*" else n for k, n in plist)
    short = name[len("x52_"):]
    if ret == "const char*":
        return f"    Q_INVOKABLE QString {short}({sig}) {{ return QString::fromUtf8({name}({args})); }}"
    if ret == "void":
        return f"    Q_INVOKABLE void {short}({sig}) {{ {name}({args}); }}"
    return f"    Q_INVOKABLE {ret} {short}({sig}) {{ return {name}({args}); }}"


# The Mac app's own, made in an AppKit file the Qt app does not build (src/app/keyboard.cpp).
MAC_ONLY = {"x52_tab_everywhere"}


def main():
    src, out = sys.argv[1], sys.argv[2]
    lines, skipped = [], []
    for ret, name, params in declarations(open(src, encoding="utf-8").read()):
        if name in MAC_ONLY:
            continue
        m = method(ret, name, params)
        (lines if m else skipped).append(m or name)
    body = "\n".join(lines)
    text = f"""// Made by tools/gen_qt_bridge.py from src/app/bridge.h at build time: do not edit.
// Left out: the Mac's own ({', '.join(sorted(MAC_ONLY))}) and those with pointer arguments: {", ".join(skipped) or "none"}
#pragma once
#include <QObject>
#include <QString>
#include "bridge.h"

class X52Bridge : public QObject {{
    Q_OBJECT
public:
    using QObject::QObject;
{body}
}};
"""
    try:
        if open(out, encoding="utf-8").read() == text:
            return
    except OSError:
        pass
    with open(out, "w", encoding="utf-8") as f:
        f.write(text)


if __name__ == "__main__":
    main()

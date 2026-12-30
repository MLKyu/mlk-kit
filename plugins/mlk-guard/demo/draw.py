#!/usr/bin/env python3
"""Draw scenes.json as one animated SVG:  python3 draw.py scenes.json scenes.svg

The still image already says everything; the lines only appear one after another.
"""
import html
import json
import sys
import textwrap

W, PAD, LINE = 860, 28, 24
BG, CARD, TEXT, DIM, BLUE, RED, GREEN, AMBER = "#1f1f1f", "#2d2f31", "#e3e3e3", "#9aa0a6", "#8ab4f8", "#f28b82", "#81c995", "#fdd663"


def rows(scene):
    out = [(TEXT, "> " + scene["prompt"])]
    edits = [s for s in scene["steps"] if s.get("tool") in ("Edit", "Write") or s.get("tool") == "Bash" and "update.py" in s["on"]]
    guards = [s for s in scene["steps"] if "guard" in s]
    stopped = len([g for g in guards if g["blocked"]])
    for s in edits[:len(edits) - stopped]:
        out.append((BLUE, "%s  %s" % (s["tool"], s["on"])))
    if stopped:
        out.append((BLUE, "%s  %s" % (edits[-stopped]["tool"], edits[-stopped]["on"])))
    g = guards[0]
    words = g["guard"].split(". ")[0].rstrip(".") + "."
    out.append((RED if g["blocked"] else AMBER, ("BLOCKED   " if g["blocked"] else "REPORTED  ") + words))
    if stopped > 1:
        out.append((DIM, "          and %d more edits blocked the same way" % (stopped - 1)))
    out.append((GREEN if g["blocked"] else AMBER, "On disk   " + (", ".join(scene["changed"]) + " changed" if scene["changed"] else "nothing changed")))
    return out


def main():
    scenes = json.load(open(sys.argv[1], encoding="utf-8"))
    y, t, body = PAD, 0.3, []
    for s in scenes:
        lines = [(c, w, i) for c, text in rows(s) for i, w in enumerate(textwrap.wrap(text, 88, break_on_hyphens=False,
                                                                               subsequent_indent=" " * (2 if text[0] == ">" else 10)))]
        height = 46 + LINE * len(lines) + 14
        body.append('<rect x="%d" y="%d" width="%d" height="%d" rx="14" fill="%s"/>' % (PAD, y, W - 2 * PAD, height, CARD))
        body.append('<text x="%d" y="%d" class="h">%s</text>' % (PAD + 20, y + 32, html.escape(s["title"])))
        for n, (color, words, part) in enumerate(lines):
            t += 0 if part else 0.7
            body.append('<text x="%d" y="%d" fill="%s" class="l" style="animation-delay:%.1fs" xml:space="preserve">%s</text>'
                        % (PAD + 20, y + 60 + LINE * n, color, t, html.escape(words)))
        y += height + 16
        t += 0.6
    alt = "Three recorded Claude Code sessions with mlk-guard: " + "; ".join(s["title"].lower() for s in scenes)
    open(sys.argv[2], "w", encoding="utf-8").write(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" role="img" aria-label="%s"><style>'
        '.h{font:600 16px -apple-system,"Segoe UI",sans-serif;fill:%s}.l{font:14px ui-monospace,Menlo,Consolas,monospace;'
        'animation:a .3s both}@keyframes a{from{opacity:.35}}@media(prefers-reduced-motion:reduce){.l{animation:none}}</style>'
        '<rect width="100%%" height="100%%" rx="18" fill="%s"/>%s</svg>\n'
        % (W, y + PAD - 16, html.escape(alt, quote=True), DIM, BG, "".join(body)))


if __name__ == "__main__":
    main()

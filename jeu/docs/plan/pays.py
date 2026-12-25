"""docs/<nom>.md -> docs/plan/pays.html (puis : node pays.js <nom> -> docs/<nom>.pdf) ; nom : nouveau_pays, nouvelle_mine"""
import os, re, html, sys
NOM = sys.argv[1] if len(sys.argv) > 1 else "nouveau_pays"
ICI = os.path.dirname(os.path.abspath(__file__))
t = open(os.path.join(ICI, "..", NOM + ".md")).read()
gras = lambda s: re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", html.escape(s, quote=False))
out, L, i = [], t.split("\n"), 0
while i < len(L):
    l = L[i]
    if l.startswith("# "): out.append("<h1>%s</h1>" % gras(l[2:]))
    elif l.startswith("## "): out.append("<h2>%s</h2>" % gras(l[3:]))
    elif l.startswith("!["): out.append('<img src="%s">' % os.path.basename(l[l.index("](") + 2:-1]))
    elif l.startswith("|"):
        R = []
        while i < len(L) and L[i].startswith("|"):
            R.append([c.strip() for c in L[i].strip().strip("|").split("|")]); i += 1
        out.append("<table><tr>%s</tr>%s</table>" % ("".join("<th>%s</th>" % gras(c) for c in R[0]), "".join("<tr>%s</tr>" % "".join("<td>%s</td>" % gras(c) for c in r) for r in R[2:])))
        continue
    elif re.match(r"(- |\d+\. )", l):
        n = "ol" if l[0].isdigit() else "ul"; q = []
        while i < len(L) and re.match(r"(- |\d+\. )", L[i]): q.append("<li>%s</li>" % gras(re.sub(r"^(- |\d+\. )", "", L[i]))); i += 1
        out.append("<%s>%s</%s>" % (n, "".join(q), n)); continue
    elif l.strip(): out.append("<p>%s</p>" % gras(l))
    i += 1
css = "@page{size:A4;margin:15mm 16mm}body{font:11pt/1.45 'DejaVu Sans',sans-serif;color:#2a2436}h1{font-size:19pt;margin:0 0 6px}h2{font-size:13.5pt;margin:16px 0 5px;color:#9a3a5a;break-after:avoid}img{width:100%;border-radius:8px}table{border-collapse:collapse;width:100%;font-size:10pt;margin:8px 0;break-inside:avoid}th,td{border:1px solid #cfc6bb;padding:5px 8px;text-align:left;vertical-align:top}th{background:#f3ece0}li{margin:3px 0}p{margin:6px 0}"
open(os.path.join(ICI, "pays.html"), "w").write("<!doctype html><meta charset=utf-8><style>%s</style>%s" % (css, "\n".join(out)))

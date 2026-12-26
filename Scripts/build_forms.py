#!/usr/bin/env python3
"""Generate every .4DForm. Object-name prefixes drive theming in cs.Shell.applyTheme()."""
import json
from pathlib import Path

FORMS = Path(__file__).resolve().parents[1] / "Project/Sources/Forms"
CLICK = ["onClick"]

class Page(dict):
    def add(self, name, type_, x, y, w, h, **kw):
        if type_ == "input":
            kw.setdefault("multiline", "yes" if kw.get("wordwrap") == "normal" else "no")
        self[name] = dict(type=type_, left=x, top=y, width=w, height=h, **kw)
    def rect(self, name, x, y, w, h, **kw):
        kw.setdefault("borderRadius", 10)
        self.add(name, "rectangle", x, y, w, h, **kw)
    def text(self, name, x, y, w, h, text, size=13, bold=False, **kw):
        if bold: kw["fontWeight"] = "bold"
        self.add(name, "text", x, y, w, h, text=text, fontSize=size, **kw)
    def bound(self, name, x, y, w, h, expr, size=13, bold=False, **kw):
        """Read-only, borderless value bound to Form."""
        if bold: kw["fontWeight"] = "bold"
        self.add(name, "input", x, y, w, h, dataSource=expr, fontSize=size, enterable=False, focusable=False,
                 borderStyle="none", hideFocusRing=True, fill="transparent", scrollbarVertical="hidden", **kw)
    def field(self, name, x, y, w, h, expr, hint="text", **kw):
        kw.setdefault("events", ["onDataChange"])
        self.add(name, "input", x, y, w, h, dataSource=expr, dataSourceTypeHint=hint, **kw)
    def button(self, name, x, y, w, h, text, **kw):
        self.add(name, "button", x, y, w, h, text=text, events=CLICK, **kw)
    def drop(self, name, x, y, w, expr):
        self.add(name, "dropdown", x, y, w, 24, dataSource=expr, dataSourceTypeHint="object", events=["onClick", "onDataChange"])
    def pic(self, name, x, y, w, h, expr, events=()):
        self.add(name, "input", x, y, w, h, dataSource=expr, dataSourceTypeHint="picture", pictureFormat="truncatedTopLeft",
                 enterable=False, focusable=False, borderStyle="none", fill="transparent",
                 scrollbarVertical="hidden", scrollbarHorizontal="hidden", events=list(events))
    def list(self, name, x, y, w, h, source, current, cols):
        self.add(name, "listbox", x, y, w, h, listboxType="collection", dataSource=source, currentItemSource=current,
                 selectionMode="single", resizingMode="legacy", rowHeight="26px", scrollbarHorizontal="automatic",
                 borderStyle="none", showHeaders=True, events=["onSelectionChange", "onDoubleClick", "onClick"],
                 columns=[dict(name=f"{name}_c{i}", dataSource=f"This.{key}", width=width, minWidth=20, truncateMode="none",
                               enterable=False, verticalAlign="middle", header=dict(name=f"{name}_h{i}", text=title))
                          for i, (key, title, width) in enumerate(cols)])

def save(name, pages, width, height, **extra):
    d = FORMS / name
    d.mkdir(parents=True, exist_ok=True)
    form = {"$4d": {"version": "1", "kind": "form"}, "width": width, "height": height, "windowTitle": "PortFlow",
            "destination": "detailScreen", "windowSizingX": "fixed", "windowSizingY": "fixed",
            "rightMargin": 0, "bottomMargin": 0, "menuBar": "Menu Bar #1", "pages": [{"objects": p} for p in pages]}
    form.update(extra)
    (d / "form.4DForm").write_text(json.dumps(form, indent="\t", ensure_ascii=False) + "\n")
    if "method" in form:
        (d / "method.4dm").write_text("Form.onFormEvent(FORM Event)\n" if name in ("Shell",) else METHODS[name])

METHODS = {}

# ---------------------------------------------------------------- shell
p0 = Page(); p = [Page() for _ in range(6)]
p0.rect("bg_page", 0, 0, 1280, 800, borderRadius=0, sizingX="fixed")
p0.rect("side_bar", 0, 0, 200, 800, borderRadius=0)
p0.text("stx_brand", 18, 16, 170, 26, "PortFlow", 22, True)
p0.bound("smu_port", 14, 44, 180, 18, "Form.portName", 11)
for i, label in enumerate(["Today", "Berth planner", "Port calls", "Search", "Billing", "Settings"], 1):
    y = 78 + (i - 1) * 38
    p0.rect(f"navbar_{i}", 0, y, 4, 32, borderRadius=0)
    p0.text(f"navt_{i}", 22, y + 7, 160, 20, label, 14)
    p0.button(f"nav_{i}", 8, y, 184, 32, "", style="custom", shortcutAccel=True, shortcutKey=str(i), focusable=False)
p0.button("btn_tour", 16, 318, 168, 28, "Guided tour")
p0.bound("stx_tourtitle", 12, 362, 176, 40, "Form.tourTitle", 13, True, wordwrap="normal")
p0.bound("smu_tourtext", 12, 404, 176, 270, "Form.tourText", 12, wordwrap="normal")
p0.button("btn_tourdo", 16, 682, 168, 28, "Do it for me")
p0.button("btn_tourback", 16, 716, 80, 28, "Back")
p0.button("btn_tournext", 104, 716, 80, 28, "Next")
p0.button("btn_tourend", 16, 750, 168, 28, "End tour")
p0.bound("tx_title", 212, 10, 500, 30, "Form.title", 22, True)
p0.bound("mu_crumb", 212, 42, 640, 18, "Form.crumb", 12)
p0.field("in_global", 912, 20, 252, 22, "Form.globalText", placeholder="Search vessels, B/L, invoices…", events=["onDataChange"])
p0.button("btn_global", 1172, 17, 92, 28, "Search")

a = p[0]
for i, label in enumerate(["Vessels alongside", "Arrivals in 48 h", "Double bookings", "Unpaid (EUR)"]):
    x = 216 + i * 265
    a.rect(f"card_t{i+1}", x, 72, 253, 84)
    a.text(f"mu_t{i+1}", x + 16, 82, 220, 18, label, 12)
    a.bound(f"tx_t{i+1}", x + 12, 104, 230, 40, f"Form.tile{i+1}", 28, True)
a.rect("card_alerts", 216, 168, 660, 342)
a.text("tx_halerts", 232, 180, 400, 20, "Exception centre — double-click to open the port call", 14, True)
a.list("lb_alerts", 224, 208, 644, 294, "Form.alerts", "Form.alert", [("severity", "Type", 64), ("title", "What", 225), ("detail", "Detail", 340)])
a.rect("card_arr", 888, 168, 376, 342)
a.text("tx_harr", 904, 180, 340, 20, "Next arrivals", 14, True)
a.list("lb_arrivals", 896, 208, 360, 294, "Form.arrivals", "Form.arrival", [("vessel", "Vessel", 130), ("eta", "ETA", 100), ("berth", "Berth", 115)])
a.rect("card_util", 216, 522, 520, 262)
a.text("tx_hutil", 232, 534, 460, 20, "Quay occupancy, last 30 days (click a bar to explore)", 14, True)
a.pic("pic_util", 232, 564, 490, 160, "Form.utilPic", CLICK)
a.button("btn_planpdf", 232, 744, 170, 28, "Berth plan PDF…")
a.button("btn_planview", 408, 744, 140, 28, "Preview plan")
a.rect("card_wx", 748, 522, 516, 262)
a.text("tx_hwx", 764, 534, 400, 20, "Wind and gusts (kn)", 14, True)
a.pic("pic_wx", 764, 564, 484, 180, "Form.weatherPic")
a.bound("mu_wxsrc", 760, 752, 496, 18, "Form.weatherSource", 10)

b = p[1]
b.button("btn_prev", 216, 70, 36, 28, "◀"); b.button("btn_today", 256, 70, 70, 28, "Today"); b.button("btn_next", 330, 70, 36, 28, "▶")
b.bound("tx_range", 376, 74, 400, 20, "Form.range", 13, True)
b.button("btn_earlier", 920, 70, 90, 28, "◀ 1 hour"); b.button("btn_later", 1014, 70, 90, 28, "1 hour ▶"); b.button("btn_suggest", 1108, 70, 156, 28, "Find a free slot")
b.rect("card_plan", 212, 104, 1056, 442, borderRadius=8)
b.pic("pic_planner", 215, 108, 1050, 434, "Form.plannerPic", CLICK)
b.rect("card_sel", 216, 556, 660, 228)
b.bound("tx_seltitle", 228, 566, 630, 22, "Form.selTitle", 15, True)
b.bound("tx_selinfo", 228, 592, 636, 82, "Form.selInfo", 12, multiline="yes", wordwrap="normal")
b.bound("ac_plmsg", 228, 680, 636, 96, "Form.plannerMessage", 12, multiline="yes", wordwrap="normal")
b.rect("card_wait", 888, 556, 376, 228)
b.text("tx_hwait", 904, 566, 340, 20, "Waiting for a berth", 14, True)
b.list("lb_waiting", 896, 592, 360, 184, "Form.waiting", "Form.waitingItem", [("vessel", "Vessel", 140), ("eta", "Requested", 110), ("loa", "LOA m", 60)])

c = p[2]
c.drop("dd_callstatus", 216, 72, 160, "Form.ddCallStatus")
c.button("btn_newcall", 384, 70, 150, 28, "New port call…")
c.list("lb_calls", 216, 104, 380, 680, "Form.calls", "Form.callItem", [("vessel", "Vessel", 160), ("status", "Status", 88), ("eta", "ETA", 110)])
c.rect("card_dossier", 608, 72, 656, 712)
c.bound("tx_dtitle", 620, 82, 632, 28, "Form.dTitle", 19, True)
c.bound("mu_dsub", 620, 112, 632, 18, "Form.dSub", 12)
c.pic("pic_life", 624, 136, 624, 58, "Form.lifePic")
c.bound("tx_facts", 620, 200, 420, 122, "Form.dFacts", 12, multiline="yes", wordwrap="normal")
c.button("btn_advance", 1052, 200, 200, 28, "Advance", defaultButton=False)
c.button("btn_cancelcall", 1052, 232, 200, 28, "Cancel call…")
c.button("btn_invoice", 1052, 264, 200, 28, "Issue invoice")
c.button("btn_dossier", 1052, 296, 200, 28, "Dossier PDF…")
for i, label in enumerate(["Manifest", "Customs", "Services", "Resources", "History"], 1):
    c.button(f"btn_tab{i}", 622 + (i - 1) * 106, 334, 104, 26, label)
c.list("lb_detail", 616, 366, 640, 334, "Form.detail", "Form.detailItem", [("a", "Item", 290), ("b", "", 140), ("c", "", 110), ("d", "Status", 80)])
c.drop("dd_pick", 620, 708, 260, "Form.ddPick")
c.button("btn_act1", 888, 706, 180, 28, "Action")
c.button("btn_act2", 1072, 706, 180, 28, "Other")
c.bound("ac_dmsg", 620, 740, 632, 40, "Form.dMessage", 12, multiline="yes", wordwrap="normal")

d = p[3]
d.rect("card_filters", 216, 72, 1048, 112)
d.text("mu_fq", 232, 80, 120, 16, "Text", 11); d.field("in_q", 232, 98, 250, 20, "Form.q", placeholder="name, B/L, IMO, number")
d.text("mu_fk", 496, 80, 120, 16, "In", 11); d.drop("dd_kind", 496, 96, 130, "Form.ddKind")
d.text("mu_fs", 634, 80, 120, 16, "Status", 11); d.drop("dd_status", 634, 96, 130, "Form.ddStatus")
d.text("mu_fb", 772, 80, 120, 16, "Berth (calls)", 11); d.drop("dd_berth", 772, 96, 150, "Form.ddBerth")
d.text("mu_ff", 932, 80, 90, 16, "Arriving from", 11); d.field("in_from", 932, 98, 90, 20, "Form.fromDate", "date")
d.text("mu_ft", 1032, 80, 90, 16, "to", 11); d.field("in_to", 1032, 98, 90, 20, "Form.toDate", "date")
d.button("btn_run", 1134, 94, 118, 28, "Search")
d.text("mu_fsv", 232, 126, 120, 16, "Saved searches", 11); d.drop("dd_saved", 232, 144, 250, "Form.ddSaved")
d.text("mu_fh", 496, 126, 120, 16, "Recent", 11); d.drop("dd_history", 496, 144, 268, "Form.ddHistory")
d.button("btn_save", 772, 142, 150, 28, "Save this search…")
d.button("btn_clear", 932, 142, 90, 28, "Clear")
d.button("btn_export", 1032, 142, 220, 28, "Export results as CSV…")
d.bound("mu_count", 216, 192, 700, 18, "Form.resultCount", 12)
d.list("lb_results", 216, 214, 1048, 570, "Form.results", "Form.result", [("kind", "Kind", 80), ("title", "Record", 340), ("detail", "Context", 370), ("status", "Status", 100), ("when", "When", 140)])

e = p[4]
e.drop("dd_invstatus", 216, 72, 160, "Form.ddInvStatus")
e.bound("ac_billmsg", 384, 74, 448, 22, "Form.billMessage", 12)
e.list("lb_invoices", 216, 104, 620, 462, "Form.invoices", "Form.invoiceItem", [("number", "Number", 108), ("billedTo", "Billed to", 170), ("vessel", "Vessel", 130), ("total", "Total", 130), ("status", "Status", 66)])
e.rect("card_inv", 848, 72, 416, 494)
e.bound("tx_invtitle", 860, 82, 392, 24, "Form.invTitle", 16, True)
e.bound("mu_invmeta", 860, 108, 392, 54, "Form.invMeta", 12, multiline="yes", wordwrap="normal")
e.list("lb_lines", 856, 166, 400, 262, "Form.invLines", "Form.invLine", [("label", "Charge", 270), ("amount", "Amount", 114)])
e.bound("tx_invtotal", 860, 434, 392, 24, "Form.invTotal", 15, True, textAlign="right")
e.button("btn_preview", 860, 466, 124, 28, "Preview"); e.button("btn_invpdf", 992, 466, 124, 28, "PDF…"); e.button("btn_statement", 1124, 466, 128, 28, "Statement…")
e.button("btn_paid", 860, 500, 124, 28, "Mark paid"); e.button("btn_void", 992, 500, 124, 28, "Void…"); e.button("btn_reissue", 1124, 500, 128, 28, "Reissue")
e.button("btn_opencall", 860, 532, 392, 28, "Open port call")
e.rect("card_dem", 216, 578, 1048, 206)
e.text("tx_hdem", 232, 588, 700, 20, "Laytime exposure — demurrage (+) and despatch (−), most recent first", 14, True)
e.list("lb_demurrage", 224, 614, 1032, 164, "Form.demurrage", "Form.demItem", [("vessel", "Vessel", 260), ("status", "Status", 140), ("allowed", "Allowed h", 130), ("used", "Used h", 130), ("amount", "Amount EUR", 340)])

f = p[5]
f.rect("card_pref", 216, 72, 430, 560)
f.text("tx_hpref", 232, 84, 300, 20, "Your preferences", 14, True)
for i, (label, expr) in enumerate([("Appearance", "Form.ddAppearance"), ("Theme", "Form.ddTheme"), ("Accent", "Form.ddAccent"), ("List density", "Form.ddDensity"), ("Start on", "Form.ddLanding"), ("Invoice currency", "Form.ddCurrency")]):
    f.text(f"mu_p{i}", 232, 120 + i * 36, 130, 18, label, 12)
    f.drop(f"dd_pref{i}", 370, 116 + i * 36, 250, expr)
f.add("cb_wx", "checkbox", 232, 338, 380, 20, text="Show weather on Today", dataSource="Form.showWeather", dataSourceTypeHint="boolean", events=CLICK)
f.add("cb_util", "checkbox", 232, 362, 380, 20, text="Show quay occupancy on Today", dataSource="Form.showUtil", dataSourceTypeHint="boolean", events=CLICK)
f.text("mu_pn", 232, 402, 130, 18, "Port name", 12); f.field("in_portname", 370, 402, 246, 20, "Form.portName")
f.text("mu_la", 232, 432, 130, 18, "Latitude", 12); f.field("in_lat", 370, 432, 100, 20, "Form.lat", "number")
f.text("mu_lo", 232, 462, 130, 18, "Longitude", 12); f.field("in_lon", 370, 462, 100, 20, "Form.lon", "number")
f.text("tx_hdemo", 232, 506, 390, 20, "Demonstration data", 14, True)
f.text("mu_demo", 232, 530, 396, 48, "Reset removes every business record, including yours, and reloads the synthetic port.", 12)
f.button("btn_reset", 232, 588, 220, 28, "Reset demonstration data…")
f.rect("card_feeds", 658, 72, 606, 712)
f.text("tx_hfeed", 674, 84, 400, 20, "External information", 14, True)
f.button("btn_wx", 674, 112, 180, 28, "Refresh forecast")
f.button("btn_fx", 862, 112, 180, 28, "Refresh exchange rates")
f.field("in_country", 674, 152, 180, 20, "Form.country", placeholder="Country name")
f.button("btn_ports", 862, 148, 240, 28, "Fetch World Port Index")
f.bound("ac_feed", 674, 182, 574, 36, "Form.feedMessage", 12, multiline="yes", wordwrap="normal")
f.bound("mu_feedinfo", 674, 224, 574, 92, "Form.feedInfo", 11, multiline="yes", wordwrap="normal")
f.list("lb_ports", 666, 322, 590, 454, "Form.ports", "Form.portItem", [("name", "Port", 210), ("locode", "LOCODE", 90), ("size", "Size", 70), ("nm", "Distance nm", 110), ("country", "Country", 90)])

save("Shell", [p0] + p, 1280, 800, method="method.4dm",
     events=["onLoad", "onUnload", "onClick", "onDoubleClick", "onSelectionChange", "onDataChange", "onCloseBox", "onTimer"])

# ---------------------------------------------------------------- new port call dialog
n = Page()
n.text("tx_h", 20, 16, 360, 24, "Register a port call", 17, True)
for i, label in enumerate(["Vessel", "Arrival date", "Arrival time", "Stay (hours)", "Origin LOCODE"]):
    n.text(f"l{i}", 20, 58 + i * 34, 120, 18, label)
n.drop("dd_vessel", 150, 54, 230, "Form.ddVessel")
for name, i, expr, hint in [("in_date", 1, "Form.day", "date"), ("in_time", 2, "Form.hour", "text"), ("in_stay", 3, "Form.stay", "number"), ("in_origin", 4, "Form.origin", "text")]:
    n.field(name, 150, 58 + i * 34, 120, 20, expr, hint)
n.button("btn_ok", 290, 240, 90, 28, "Register", action="accept", defaultButton=True)
n.button("btn_no", 190, 240, 90, 28, "Cancel", action="cancel")
save("NewCall", [Page(), n], 400, 288)

# ---------------------------------------------------------------- printed documents (fixed black on white)
def printer(name, height, page, events=None):
    METHODS[name] = "If (FORM Event.code=On Printing Detail)\n\tDOC_Style(\"%s\")\nEnd if\n" % name
    extra = dict(markerHeader=0, markerBody=height, markerBreak=height, markerFooter=height, events=["onPrintingDetail"])
    if events: extra["method"] = "method.4dm"
    save(name, [Page(), page], 555, height, **extra)

def label(pg, name, x, y, w, h, expr, size=9, bold=False, align=None, **kw):
    if bold: kw["fontWeight"] = "bold"
    if align: kw["textAlign"] = align
    pg.add(name, "input", x, y, w, h, dataSource=expr, fontSize=size, enterable=False, borderStyle="none",
           fill="transparent", stroke="#17252E", scrollbarVertical="hidden", scrollbarHorizontal="hidden", **kw)

h = Page()
h.rect("band", 0, 0, 555, 6, borderRadius=0, fill="#0E2A3B", stroke="#0E2A3B")
label(h, "port", 0, 12, 300, 16, "Form.port", 11, True)
label(h, "pageno", 395, 12, 160, 14, "Form.pageLabel", 8, align="right")
label(h, "title", 0, 30, 360, 24, "Form.title", 18, True)
label(h, "number", 355, 30, 200, 24, "Form.number", 16, True, "right")
label(h, "sub", 0, 54, 555, 14, "Form.subtitle", 10)
label(h, "left", 0, 72, 280, 56, "Form.left", 9, multiline="yes", wordwrap="normal")
label(h, "right", 315, 72, 240, 56, "Form.right", 9, align="right", multiline="yes", wordwrap="normal")
printer("DocHead", 130, h)
s = Page()
label(s, "c1", 0, 8, 555, 16, "Form.c1", 11, True)
s.add("rule", "line", 0, 24, 555, 0, stroke="#0F8B8D", strokeWidth=1)
printer("DocSection", 26, s)
r = Page()
r.rect("shade", 0, 0, 555, 16, borderRadius=0, fill="#E6ECEF", stroke="transparent")
r.add("rule", "line", 0, 0, 555, 0, stroke="#17252E", strokeWidth=1)
label(r, "c1", 0, 2, 232, 13, "Form.c1"); label(r, "c2", 234, 2, 80, 13, "Form.c2"); label(r, "c3", 316, 2, 68, 13, "Form.c3")
label(r, "c4", 386, 2, 78, 13, "Form.c4"); label(r, "c5", 466, 2, 89, 13, "Form.c5", align="right")
printer("DocRow", 17, r, True)
g = Page()
g.pic("figure", 0, 6, 555, 58, "Form.figure")
printer("DocFig", 70, g)
t = Page()
t.add("rule", "line", 0, 4, 555, 0, stroke="#B8C2C9", strokeWidth=1)
label(t, "footer", 0, 8, 420, 24, "Form.footer", 8, multiline="yes", wordwrap="normal")
label(t, "port", 425, 8, 130, 12, "Form.port", 8, align="right")
printer("DocFoot", 34, t)
print("forms written")

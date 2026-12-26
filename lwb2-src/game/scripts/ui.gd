class_name UI
const GOLD := Color("d9a441"); const GOLDD := Color("7d5a24"); const INK := Color("120e0b"); const PANEL := Color("1b1511"); const TEXT := Color("f0e4c8"); const SUB := Color("a99a7c")
static func box(bg: Color, bd: Color, w := 2, pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color=bg; s.border_color=bd; s.set_border_width_all(w); s.anti_aliasing=false; s.content_margin_left=pad; s.content_margin_right=pad; s.content_margin_top=pad*.6; s.content_margin_bottom=pad*.6; return s
static func theme() -> Theme:
	var t := Theme.new(); t.default_font=load("res://fonts/Galmuri11.ttf"); t.default_font_size=13; var b := load("res://fonts/Galmuri11-Bold.ttf")
	t.set_font("font","Button",b); t.set_font_size("font_size","Button",13)
	for q in [["normal",Color("2a211a"),GOLDD],["hover",Color("362a20"),GOLD],["pressed",Color("4a3519"),GOLD],["disabled",Color("1d1814"),Color("3b3126")],["hover_pressed",Color("5a411d"),GOLD]]: t.set_stylebox(q[0],"Button",box(q[1],q[2]))
	t.set_stylebox("focus","Button",StyleBoxEmpty.new())
	for q in ["font_color","font_hover_color","font_focus_color"]: t.set_color(q,"Button",TEXT)
	t.set_color("font_pressed_color","Button",Color("ffd98a")); t.set_color("font_hover_pressed_color","Button",Color("ffd98a")); t.set_color("font_disabled_color","Button",Color("6b5e4b")); t.set_color("font_color","Label",TEXT)
	t.set_stylebox("panel","PanelContainer",box(PANEL,GOLDD)); return t
static func label(s: String, size := 13, c := TEXT, bold := false) -> Label:
	var l := Label.new(); l.text=s; l.add_theme_font_size_override("font_size",size); l.add_theme_color_override("font_color",c)
	if bold: l.add_theme_font_override("font",load("res://fonts/Galmuri11-Bold.ttf"))
	return l
static func button(s: String, f: Callable, primary := false, toggle := false) -> Button:
	var b := Button.new(); b.text=s; b.custom_minimum_size=Vector2(44,44); b.toggle_mode=toggle
	if primary:
		b.add_theme_stylebox_override("normal",box(Color("c08a2e"),Color("ffe09a"))); b.add_theme_stylebox_override("hover",box(Color("d29b3b"),Color("fff0c0"))); b.add_theme_stylebox_override("pressed",box(Color("8f6420"),Color("ffe09a")))
		for q in ["font_color","font_hover_color","font_pressed_color"]: b.add_theme_color_override(q,Color("23170a"))
	if toggle: b.toggled.connect(f)
	else: b.pressed.connect(f)
	return b
static func hb(gap := 8) -> HBoxContainer: var h := HBoxContainer.new(); h.add_theme_constant_override("separation",gap); return h
static func vb(gap := 8) -> VBoxContainer: var h := VBoxContainer.new(); h.add_theme_constant_override("separation",gap); return h
static func flow(gap := 6) -> HFlowContainer: var h := HFlowContainer.new(); h.add_theme_constant_override("h_separation",gap); h.add_theme_constant_override("v_separation",gap); h.alignment=FlowContainer.ALIGNMENT_CENTER; return h
static func grid(n: int) -> GridContainer: var h := GridContainer.new(); h.columns=n; h.add_theme_constant_override("h_separation",6); h.add_theme_constant_override("v_separation",6); return h

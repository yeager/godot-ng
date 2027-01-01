extends SceneTree
# Checks the vendor upscaler queries on any renderer, including headless and OpenGL.
# Arguments after --: names of the backends this build should contain, from dlss, xess and fidelityfx.

const QUERIES := {
	"dlss": ["has_dlss_support", "is_dlss_supported"],
	"xess": ["has_xess_support", "is_xess_supported"],
	"fidelityfx": ["has_fidelityfx_support", "is_fidelityfx_supported"],
}

func _initialize() -> void:
	var expected := OS.get_cmdline_user_args()
	var failed := false
	for backend: String in QUERIES:
		var names: Array = QUERIES[backend]
		for query: String in names:
			if not ClassDB.class_has_method("RenderingServer", query):
				printerr("Missing query: ", query)
				failed = true
		if failed:
			break
		var compiled := bool(RenderingServer.call(names[0]))
		var supported := bool(RenderingServer.call(names[1]))
		print(backend, " | compiled: ", compiled, " | supported: ", supported)
		if compiled != (backend in expected):
			printerr(backend, ": compiled state does not match the expected backends")
			failed = true
		if supported and not compiled:
			printerr(backend, ": supported without a compiled backend")
			failed = true
		if supported and RenderingServer.get_current_rendering_method() != "forward_plus":
			printerr(backend, ": supported outside Forward+")
			failed = true
	quit(1 if failed else 0)

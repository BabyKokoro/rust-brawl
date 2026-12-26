"""Makes an exported web build update itself. Run it after every web export.

Godot's service worker keeps serving files from an older version, even after a hard refresh.
This adds version.json and a small check to the page: when the server has another version,
the stored files are replaced once and the page loads again.
Usage: python3 tools/web/patch_web_build.py build/web
"""
import json
import os
import re
import shutil
import sys

FOLDER = sys.argv[1]
FILES = ["index.html", "index.js", "index.pck", "index.wasm", "index.audio.worklet.js", "index.audio.position.worklet.js"]
HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = os.path.join(HERE, "..", "..", "assets", "fonts")
# Pictures and letters of the loading screen, shell.html.
LOADING = [os.path.join(HERE, "loading_start.jpg"), os.path.join(HERE, "loading_sunset_docks.jpg"),
           os.path.join(HERE, "loading_test_arena.jpg"),
           os.path.join(FONTS, "chakra_petch_bold.woff2"), os.path.join(FONTS, "chakra_petch_medium.woff2")]
LOADING_NAMES = [os.path.basename(path) for path in LOADING]

WORKER_CHANGES = [
    # The loading screen also works without a connection.
    ('const CACHED_FILES = ["index.html",', 'const CACHED_FILES = ["index.html",' + "".join(json.dumps(name) + "," for name in LOADING_NAMES)),
    # Every app of this account shares one address, so the stored files carry the name of this repo.
    ("const CACHE_PREFIX = 'RUST BRAWL-sw-cache-';", "const CACHE_PREFIX = 'rust-brawl-sw-cache-';\n"
     "const OLD_PREFIX = 'RUST BRAWL-sw-cache-'; // used until v0.3.1"),
    # Each folder of the site (play, preview/pr-2) keeps its own cache.
    ("const CACHE_NAME = CACHE_PREFIX + CACHE_VERSION;",
     "const CACHE_SCOPE = CACHE_PREFIX + new URL(self.registration.scope).pathname + '-';\n"
     "const CACHE_NAME = CACHE_SCOPE + CACHE_VERSION;"),
    ("key.startsWith(CACHE_PREFIX) && key !== CACHE_NAME", "(key.startsWith(CACHE_SCOPE) || key.startsWith(OLD_PREFIX)) && key !== CACHE_NAME"),
    # Never fill the cache from the browser's own older copies.
    ("cache.addAll(CACHED_FILES)", "cache.addAll(CACHED_FILES.map((name) => new Request(name, { cache: 'reload' })))"),
    ("\tlet response = await event.preloadResponse;\n\tif (response == null) {\n\t\t// Or, go over network.\n"
     "\t\tresponse = await self.fetch(event.request);\n\t}",
     "\t// Ask the server whether the file changed.\n"
     "\tlet response = await self.fetch(event.request.url, { cache: 'no-cache' });"),
    ("('navigationPreload' in self.registration) ? self.registration.navigationPreload.enable() : Promise.resolve()", "Promise.resolve()"),
]

PAGE_CHECK = """<script>
// Added by tools/web/patch_web_build.py: replaces stored files from an older version.
(async function () {
	const BUILD = %(build)s;
	const FILES = %(files)s;
	const folder = new URL('.', location.href).pathname;
	const mark = 'rust-brawl-build:' + folder;
	if (!('caches' in window)) {
		return;
	}
	try {
		const latest = (await (await fetch('version.json', { cache: 'no-store' })).json()).build;
		if (localStorage.getItem(mark) === latest && BUILD === latest) {
			return;
		}
		const names = (await caches.keys()).filter((name) => name.startsWith('rust-brawl-sw-cache-' + folder + '-') || name.startsWith('RUST BRAWL-sw-cache-'));
		if (names.length === 0 && BUILD === latest) {
			localStorage.setItem(mark, latest);
			return;
		}
		await Promise.all(names.map((name) => caches.delete(name)));
		await Promise.all(FILES.map((name) => fetch(name, { cache: 'no-cache' }).then((answer) => answer.arrayBuffer())));
		localStorage.setItem(mark, latest);
		// Only once per version, so a server problem can never cause endless loading.
		if (sessionStorage.getItem(mark) !== latest) {
			sessionStorage.setItem(mark, latest);
			location.reload();
		}
	} catch (error) {
		console.log('Version check skipped: ' + error);
	}
}());
</script>
"""

# After every frame the engine asked the graphics card whether SCISSOR_TEST (3089) is on, and waited until the
# card had read all commands of the frame. The answer is already known here, so nobody has to wait.
ENGINE_CHANGES = [
    ("_emscripten_glEnable=x0=>GLctx.enable(x0)", "_emscripten_glEnable=x0=>{if(x0===3089)GLctx.scissorIsOn=true;GLctx.enable(x0)}"),
    ("_emscripten_glDisable=x0=>GLctx.disable(x0)", "_emscripten_glDisable=x0=>{if(x0===3089)GLctx.scissorIsOn=false;GLctx.disable(x0)}"),
    ("var prevScissorTest=gl.getParameter(3089)", "var prevScissorTest=gl.scissorIsOn===true"),
]


def patch(name, changes):
    path = os.path.join(FOLDER, name)
    with open(path) as f:
        text = f.read()
    for old, new in changes:
        if text.count(old) != 1:
            sys.exit(f"{name} looks different after this export, please check this part:\n{old}")
        text = text.replace(old, new)
    with open(path, "w") as f:
        f.write(text)


with open(os.path.join(FOLDER, "index.service.worker.js")) as f:
    build = re.search(r"const CACHE_VERSION = '([^']+)'", f.read()).group(1)
for path in LOADING:
    shutil.copy(path, FOLDER)
patch("index.service.worker.js", WORKER_CHANGES)
patch("index.js", ENGINE_CHANGES)
patch("index.html", [("</head>", PAGE_CHECK % {"build": json.dumps(build), "files": json.dumps(FILES + LOADING_NAMES)} + "</head>")])
# The scope keeps the installed app inside its own folder. The id stays what it always was, see docs/RULES.md.
path = os.path.join(FOLDER, "index.manifest.json")
with open(path) as f:
    manifest = json.load(f)
manifest["scope"] = "./"
with open(path, "w") as f:
    json.dump(manifest, f)
with open(os.path.join(FOLDER, "version.json"), "w") as f:
    json.dump({"build": build}, f)
print("Web build patched, build", build)

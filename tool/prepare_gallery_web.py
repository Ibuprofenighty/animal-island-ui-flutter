"""Give the generated Gallery entry files content identities for static hosting.

GitHub Pages can retain a prior Flutter service worker and unversioned files.
Publish one content-named bootstrap and one content-named copy of each
application file, with no duplicate runtime: the script, and the WebAssembly
module and support script of a `flutter build web --wasm` output. The Gallery
index preloads all three by name, so that is the build to run this on.
Run after `flutter build web --wasm`, before uploading the generated directory.
"""
from pathlib import Path
import hashlib
import json

# Bootstrap key and file of the application script, then of the two files
# only a WebAssembly build has.
SCRIPT = ("mainJsPath", "main.dart.js")
WASM = (("mainWasmPath", "main.dart.wasm"), ("jsSupportRuntimePath", "main.dart.mjs"))


def _content_name(name, data):
    stem, extension = name.split(".", 1)
    return stem + "." + hashlib.sha256(data).hexdigest()[:16] + "." + extension


def prepare(directory):
    root = Path(directory)
    bootstrap = root / "flutter_bootstrap.js"
    index = root / "index.html"
    loader = bootstrap.read_text(encoding="utf-8")
    entries = [SCRIPT]
    present = [(root / name).is_file() for _, name in WASM]
    if any(present):
        if not all(present):
            raise FileNotFoundError("Expected both files of the WebAssembly build")
        entries += WASM
    names = {}
    for key, name in entries:
        renamed = _content_name(name, (root / name).read_bytes())
        old_path = json.dumps(key) + ":" + json.dumps(name)
        if loader.count(old_path) != 1:
            raise ValueError("Expected one generated " + key + " entry")
        loader = loader.replace(old_path, json.dumps(key) + ":" + json.dumps(renamed))
        names[name] = renamed
    if 'Path":"main.dart.' in loader:
        raise ValueError("The bootstrap names an application file that was not renamed")
    loader_bytes = loader.encode("utf-8")
    bootstrap_name = _content_name("flutter_bootstrap.js", loader_bytes)
    html = index.read_text(encoding="utf-8")
    if html.count('src="flutter_bootstrap.js"') != 1:
        raise ValueError("Expected one bootstrap script in Gallery index")
    html = html.replace('src="flutter_bootstrap.js"', 'src="' + bootstrap_name + '"')
    # The index preloads the application files by name; keep those names
    # pointing at the renamed files, or the browser downloads files nothing
    # runs. It names all three, so the build must be a WebAssembly build.
    for _, name in (SCRIPT, *WASM):
        if html.count("'" + name + "'") != 1:
            raise ValueError("Expected one preload of " + name + " in Gallery index")
        if name not in names:
            raise FileNotFoundError("The Gallery index preloads " + name + "; build with --wasm")
        html = html.replace("'" + name + "'", "'" + names[name] + "'")
    if any((root / renamed).exists() for renamed in [*names.values(), bootstrap_name]):
        raise FileExistsError("Use a fresh Flutter build output")
    for name, renamed in names.items():
        (root / name).rename(root / renamed)
    bootstrap.write_bytes(loader_bytes)
    bootstrap.rename(root / bootstrap_name)
    index.write_text(html, encoding="utf-8", newline="\n")
    result = {"app": names["main.dart.js"], "bootstrap": bootstrap_name}
    if len(names) > 1:
        result.update(wasm=names["main.dart.wasm"], support=names["main.dart.mjs"])
    return result


if __name__ == "__main__":
    print(json.dumps(prepare(Path(__file__).resolve().parents[1] / "example/build/web")))

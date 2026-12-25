from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urlparse
import subprocess
import tempfile
import sys

ROOT = Path(__file__).resolve().parents[2]

class Inspector(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.scripts = []
        self.links = []
        self.in_script = False
        self.script_src = None
        self.buffer = []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == "script":
            self.in_script = True
            self.script_src = attrs.get("src")
            self.buffer = []
        if tag in ("a", "link", "img", "script"):
            attr = "href" if tag in ("a", "link") else "src"
            value = attrs.get(attr)
            if value:
                self.links.append(value)

    def handle_data(self, data):
        if self.in_script and not self.script_src:
            self.buffer.append(data)

    def handle_endtag(self, tag):
        if tag == "script" and self.in_script:
            if not self.script_src:
                self.scripts.append("".join(self.buffer))
            self.in_script = False
            self.script_src = None

errors = []
html_files = sorted(ROOT.glob("*.html"))
for page in html_files:
    parser = Inspector()
    parser.feed(page.read_text(encoding="utf-8"))
    for index, source in enumerate(parser.scripts, 1):
        if not source.strip():
            continue
        with tempfile.NamedTemporaryFile("w", suffix=".js", encoding="utf-8") as temp:
            temp.write(source)
            temp.flush()
            result = subprocess.run(["node", "--check", temp.name], capture_output=True, text=True)
            if result.returncode:
                errors.append(f"{page.name} inline script {index}: {result.stderr.strip()}")
    for link in parser.links:
        parsed = urlparse(link)
        if parsed.scheme or link.startswith(("#", "data:", "mailto:", "tel:", "javascript:")):
            continue
        target = (page.parent / parsed.path).resolve()
        if parsed.path and not target.exists():
            errors.append(f"{page.name}: broken local reference {link}")

if errors:
    print("\\n".join(errors))
    sys.exit(1)
print(f"Validated {len(html_files)} HTML pages: inline JavaScript syntax and local references passed.")

"""Download release assets using existing Git credentials without printing secrets."""
import json
import os
from pathlib import Path
import subprocess
import sys
import urllib.request

version, name, destination = sys.argv[1:]
env = dict(os.environ, GIT_TERMINAL_PROMPT='0')
result = subprocess.run(['git', 'credential', 'fill'], input='protocol=https\nhost=github.com\npath=EatingsoilLang/Semra_Deploy.git\n\n', text=True, capture_output=True, env=env)
credentials = dict(line.split('=', 1) for line in result.stdout.splitlines() if '=' in line)
token = credentials.get('password', '')
if not token:
    sys.exit('GitHub credentials unavailable. Sign in with an authorized account or run gh auth login.')

def request(url, accept):
    req = urllib.request.Request(url, headers={'Accept': accept})
    # urllib does not forward unredirected headers to the signed asset host.
    req.add_unredirected_header('Authorization', 'Bearer ' + token)
    return urllib.request.urlopen(req, timeout=120)

try:
    base = 'https://api.github.com/repos/EatingsoilLang/Semra_Deploy'
    with request(base + '/releases/tags/' + version, 'application/vnd.github+json') as response:
        release = json.load(response)
    asset = next(item for item in release['assets'] if item['name'] == name)
    with request(asset['url'], 'application/octet-stream') as response, Path(destination).open('wb') as output:
        while True:
            block = response.read(4 * 1024 * 1024)
            if not block:
                break
            output.write(block)
except Exception as exc:
    sys.exit('Release download failed (' + type(exc).__name__ + '). Check repository permissions and network access.')

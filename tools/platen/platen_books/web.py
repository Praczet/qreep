"""One polite way to the book sources."""
import json
import urllib.error
import urllib.parse
import urllib.request

from . import BookError

AGENT = "platen-books/1.0"


def fetch(url, params=None, timeout=12, limit=8_000_000):
    if params:
        url += "?" + urllib.parse.urlencode(params)
    request = urllib.request.Request(url, headers={"User-Agent": AGENT})
    try:
        with urllib.request.urlopen(request, timeout=timeout) as reply:
            return reply.read(limit)
    except (urllib.error.URLError, TimeoutError, OSError) as problem:
        reason = getattr(problem, "reason", problem)
        raise BookError(f"{urllib.parse.urlsplit(url).hostname} did not answer ({getattr(problem, 'code', None) or reason}).") from None


def fetch_json(url, params=None, timeout=12):
    try:
        return json.loads(fetch(url, params, timeout))
    except ValueError:
        raise BookError(f"{urllib.parse.urlsplit(url).hostname} sent something that is not JSON.") from None

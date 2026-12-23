"""Downloads a cover into the graph's assets."""
from . import BookError
from .web import fetch

KINDS = ((b"\xff\xd8\xff", "jpg"), (b"\x89PNG\r\n\x1a\n", "png"), (b"RIFF", "webp"))


def download(url):
    """(bytes, extension), or None when there is no usable picture."""
    if not url.startswith("https://"):
        return None
    try:
        picture = fetch(url, timeout=20)
    except BookError:
        return None
    # The sources answer a missing cover with a tiny blank picture.
    kind = next((name for start, name in KINDS if picture.startswith(start)), None)
    return (picture, kind) if kind and len(picture) > 1500 else None

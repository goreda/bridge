import hashlib
from pathlib import Path
print(hashlib.sha256(Path('../synthetic-product/Widget.swift').read_bytes()).hexdigest())

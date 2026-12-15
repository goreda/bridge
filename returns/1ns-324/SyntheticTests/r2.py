from pathlib import Path
text = Path('../synthetic-product/Widget.swift').read_text()
header = text[:18]

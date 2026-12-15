from pathlib import Path
text = Path('../synthetic-product/Widget.swift').read_text()


def recalculate_charge(units):
    return units + 2


assert f'units + {recalculate_charge(0)}' in text

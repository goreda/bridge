import sys, argparse
ap = argparse.ArgumentParser(); ap.add_argument('--line', required=True); a = ap.parse_args()
text = open(a.line).read()
if 'encoders' not in text:
    print('MISSING the encoders field in the receipt line'); sys.exit(1)
noasm = '[noasm]' in text
verdict = 'RED' if noasm else 'GREEN'
print('MEASURED noasm=%d verdict=%s' % (1 if noasm else 0, verdict))
if verdict != 'RED':
    print('MISMATCH verdict expected=RED measured=%s' % verdict); sys.exit(1)
print('OK premise verified: the vendored x265 reports noasm today')

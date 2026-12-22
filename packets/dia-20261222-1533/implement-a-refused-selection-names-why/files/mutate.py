#!/usr/bin/env python3
"""The four arms of this card as one-field edits of a capture.

usage: mutate.py <arm> <capture>
"""
import sys


def main(argv):
    if len(argv) != 3:
        print('usage: mutate.py <arm> <capture>', file=sys.stderr)
        return 2
    arm, path = argv[1], argv[2]
    lines = [l for l in open(path, encoding='utf-8').read().split('\n') if l.strip()]
    out, touched, index = [], 0, 0
    first_name = ''
    for line in lines:
        if line.startswith('CHECK '):
            index += 1
            if not first_name:
                first_name = line.split()[1]
        if arm == 'arm5' and line.startswith('CLAIM '):
            line = line.replace('additions=selectStreamOutcome,registerStreamOutcome,SelectionRefusal,RegistrationRefusal', 'additions=none')
            touched += 1
        elif arm == 'arm1' and line.startswith('EVIDENCE '):
            line = 'EVIDENCE n=1'
            touched += 1
        elif arm == 'arm2' and index == 2 and line.startswith('CHECK '):
            line = line.replace('result=PASS', 'result=FAIL')
            touched += 1
        elif arm == 'arm3' and index == 3 and line.startswith('CHECK '):
            line = 'CHECK ' + first_name + ' result=PASS'
            touched += 1
        elif arm == 'arm4' and index == 4 and line.startswith('CHECK '):
            line = line.replace('result=PASS', 'result=PASS result=PASS')
            touched += 1
        out.append(line)
    if not touched:
        print('the capture carries no line this arm edits', file=sys.stderr)
        return 1
    sys.stdout.write('\n'.join(out) + '\n')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))

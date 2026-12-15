#!/usr/bin/env python3
"""Read-only, static checker for the documented synthetic harness rules."""
import argparse
import ast
import os
from pathlib import Path
import re
import shlex
import shutil
import stat

RULES = ('R1', 'R2', 'R3', 'R4', 'R5')


class NotRun(Exception):
    pass


class Parser(argparse.ArgumentParser):
    def error(self, message):
        raise NotRun('invalid arguments')


def under(value, root, here):
    path = Path(value)
    try:
        path = (here / path).resolve()
        return path.is_relative_to(root)
    except (OSError, RuntimeError, ValueError):
        return False


def command_rules(argv, root, here, compiler):
    if not argv:
        return set()
    name, args = Path(argv[0]).name, argv[1:]
    if name == 'swift' and args[:1] == ['build']:
        if '--package-path' in args:
            i = args.index('--package-path') + 1
            product = i < len(args) and under(args[i], root, here)
        else:
            paths = [a.split('=', 1)[1] for a in args if a.startswith('--package-path=')]
            product = under(paths[0] if paths else '.', root, here)
        return {'R5'} if product else set()
    if name not in {'swiftc', compiler}:
        return set()
    if not any(a.endswith('.swift') and under(a, root, here) for a in args):
        return set()
    if {'-emit-library', '-emit-module', '-emit-executable'}.intersection(args):
        return {'R5'}
    return {'R1'} if {'-o', '-typecheck'}.intersection(args) else set()


def shell_commands(text):
    for line in text.replace('\\\n', '').splitlines():
        try:
            lex = shlex.shlex(line, posix=True, punctuation_chars=';&|')
            lex.whitespace_split = True
            tokens = list(lex)
        except ValueError:
            continue
        group = []
        for token in tokens + [';']:
            if token and all(c in ';&|' for c in token):
                while group and (group[0] in {'command', 'exec', 'then', 'do'} or
                                 re.fullmatch(r'[A-Za-z_]\w*=.*', group[0])):
                    group.pop(0)
                if group:
                    yield group
                group = []
            else:
                group.append(token)


def literal(node):
    if isinstance(node, ast.Constant) and isinstance(node.value, str):
        return node.value
    if isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id == 'Path' and len(node.args) == 1:
        return literal(node.args[0])
    if isinstance(node, ast.BinOp) and isinstance(node.op, ast.Div):
        left, right = literal(node.left), literal(node.right)
        if left is not None and right is not None:
            return str(Path(left) / right)
    return None


def python_rules(text, root, here, compiler):
    try:
        tree = ast.parse(text)
    except SyntaxError:
        return set()
    nodes = list(ast.walk(tree))
    result = set()
    aliases = {}
    for n in nodes:
        if isinstance(n, ast.Import):
            aliases.update({a.asname or a.name: a.name for a in n.names})
        elif isinstance(n, ast.ImportFrom) and n.module:
            aliases.update({a.asname or a.name: n.module + '.' + a.name for a in n.names})

    def name(node):
        if isinstance(node, ast.Name):
            return aliases.get(node.id, node.id)
        if isinstance(node, ast.Attribute):
            return name(node.value) + '.' + node.attr
        return ''

    for n in nodes:
        if not isinstance(n, ast.Call) or not n.args:
            continue
        if name(n.func) in {'subprocess.run', 'subprocess.call', 'subprocess.check_call',
                            'subprocess.check_output', 'subprocess.Popen'}:
            if isinstance(n.args[0], (ast.List, ast.Tuple)):
                args = [literal(a) for a in n.args[0].elts]
                if all(a is not None for a in args):
                    result |= command_rules(args, root, here, compiler)

    paths, handles, read_text = {}, set(), set()

    def path(node):
        return paths.get(node.id) if isinstance(node, ast.Name) else literal(node)

    def product_path(node):
        value = path(node)
        return value is not None and under(value, root, here)

    def product_open(node):
        if not isinstance(node, ast.Call):
            return False
        if name(node.func) in {'open', 'io.open', 'builtins.open'} and node.args:
            return product_path(node.args[0])
        return (isinstance(node.func, ast.Attribute) and node.func.attr == 'open' and
                product_path(node.func.value))

    def source_read(node):
        if isinstance(node, ast.Name):
            return node.id in read_text
        if not isinstance(node, ast.Call) or not isinstance(node.func, ast.Attribute):
            return False
        obj, method = node.func.value, node.func.attr
        if method in {'read_text', 'read_bytes'}:
            return product_path(obj)
        if method in {'read', 'readlines'}:
            return product_open(obj) or isinstance(obj, ast.Name) and obj.id in handles
        if method in {'split', 'splitlines', 'decode', 'strip'}:
            return source_read(obj)
        return False

    # Walk literal assignments to a fixed point to catch simple local aliases.
    # This intentionally does not simulate control flow or arbitrary Python.
    for _ in range(len(nodes) + 1):
        before = (len(paths), len(handles), len(read_text))
        for n in nodes:
            if isinstance(n, ast.With):
                for item in n.items:
                    if isinstance(item.optional_vars, ast.Name) and product_open(item.context_expr):
                        handles.add(item.optional_vars.id)
            if isinstance(n, (ast.Assign, ast.AnnAssign)):
                targets = n.targets if isinstance(n, ast.Assign) else [n.target]
                for t in targets:
                    if not isinstance(t, ast.Name):
                        continue
                    value = path(n.value)
                    if value is not None:
                        paths.setdefault(t.id, value)
                    if product_open(n.value):
                        handles.add(t.id)
                    if source_read(n.value):
                        read_text.add(t.id)
        if before == (len(paths), len(handles), len(read_text)):
            break

    if any(isinstance(n, ast.Subscript) and source_read(n.value) for n in nodes):
        result.add('R2')
    local_logic = {n.name for n in nodes if isinstance(n, ast.FunctionDef) and
                   any(isinstance(child, (ast.BinOp, ast.BoolOp, ast.Compare, ast.If, ast.For))
                       for child in ast.walk(n))}
    for n in nodes:
        if isinstance(n, ast.Assert):
            parts = list(ast.walk(n.test))
            if any(source_read(p) for p in parts) and any(
                isinstance(p, ast.Call) and isinstance(p.func, ast.Name) and p.func.id in local_logic
                for p in parts
            ):
                result.add('R3')
    return result


# Ignore comments and string literals before looking for Swift imports.
SWIFT_STRING_START = re.compile(r'(#+)?("""|")')


def swift_code(text):
    out = []
    i = 0
    while i < len(text):
        j = i + 1
        if text.startswith('//', i):
            j = text.find('\n', i)
            j = len(text) if j < 0 else j
        elif text.startswith('/*', i):
            depth, j = 1, i + 2
            while depth and j < len(text):
                if text.startswith('/*', j):
                    depth, j = depth + 1, j + 2
                elif text.startswith('*/', j):
                    depth, j = depth - 1, j + 2
                else:
                    j += 1
        elif (m := SWIFT_STRING_START.match(text, i)):
            hashes, quote = m.group(1) or '', m.group(2)
            end = quote + hashes
            j = i + len(m.group())
            while j < len(text):
                if text.startswith(end, j):
                    j += len(end)
                    break
                j += 2 if not hashes and text[j] == '\\' else 1
        else:
            out.append(text[i])
            i = j
            continue
        out.append(''.join('\n' if c == '\n' else ' ' for c in text[i:j]))
        i = j
    return ''.join(out)


def findings(path, text, product_root, targets, compiler):
    suffix = path.suffix.lower()
    if suffix == '.swift':
        imported = set(re.findall(
            r'(?:^|;)\s*(?:@\w+(?:\([^\n]*\))?\s+)*import\s+'
            r'(?:(?:typealias|struct|class|enum|protocol|let|var|func)\s+)?([A-Za-z_]\w*)',
            swift_code(text), re.MULTILINE))
        return set() if imported & targets else {'R4'}
    if suffix == '.py':
        return python_rules(text, product_root, path.parent, compiler)
    if suffix in {'.sh', '.bash', '.zsh'} or re.match(r'#![^\n]*\b(?:sh|bash|zsh)\b', text):
        return set().union(*(command_rules(c, product_root, path.parent, compiler)
                             for c in shell_commands(text)))
    return set()


def scan(product_root, tests_root, targets, compiler):
    def unreadable(_error):
        raise NotRun('test directory unreadable')

    for directory, subdirs, files in os.walk(tests_root, onerror=unreadable, followlinks=False):
        subdirs.sort()
        for directory_name in subdirs:
            if (Path(directory) / directory_name).is_symlink():
                raise NotRun('symlink in test tree')
        for filename in sorted(files):
            path = Path(directory) / filename
            try:
                mode = path.lstat().st_mode
                if not stat.S_ISREG(mode):
                    raise NotRun('non-regular test file')
                if not mode & 0o444:
                    raise NotRun('test file unreadable')
                text = path.read_text(encoding='utf-8')
            except (OSError, UnicodeError):
                raise NotRun('test file unreadable') from None
            yield path.relative_to(tests_root), findings(path, text, product_root, targets, compiler)


def main():
    parser = Parser()
    parser.add_argument('--product-root', type=Path, required=True)
    parser.add_argument('--tests-root', type=Path, required=True)
    parser.add_argument('--product-target', action='append', required=True)
    parser.add_argument('--swiftc', default='swiftc')
    try:
        args = parser.parse_args()
        compiler = shutil.which(args.swiftc)
        if compiler is None:
            raise NotRun('swiftc unavailable')
        if not args.product_root.is_dir() or not args.tests_root.is_dir():
            raise NotRun('root missing')
        product, tests = args.product_root.resolve(), args.tests_root.resolve()
        if product.is_relative_to(tests) or tests.is_relative_to(product):
            raise NotRun('roots overlap')
        rows = [rules for _, rules in scan(product, tests, set(args.product_target), Path(compiler).name)]
    except (NotRun, OSError, RuntimeError) as exc:
        reason = str(exc) if isinstance(exc, NotRun) else 'scan unavailable'
        print(f'NOT_RUN reason={reason}')
        return 3
    violations = sum(bool(r & {'R1', 'R4'}) for r in rows)
    print('HARNESS-TRUTH', f'scanned={len(rows)}', f'flagged={sum(bool(r) for r in rows)}',
          f'violations={violations}', f'report_only={sum(bool(r) and r <= {"R2", "R3"} for r in rows)}',
          *(f'{key}={sum(key in r for r in rows)}' for key in RULES))
    return int(bool(violations))


if __name__ == '__main__':
    raise SystemExit(main())

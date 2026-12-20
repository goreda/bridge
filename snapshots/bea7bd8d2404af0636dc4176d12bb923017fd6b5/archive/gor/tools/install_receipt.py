#!/usr/bin/env python3
"""Publish one install receipt to refs/heads/install-receipts, or say why it stays on disk.

The update already knows the identity of the build it installed. What the repository lacked was a
stable, machine-readable record of it that does not wait for the owner to send a log: one file per
delivery, install-receipts/<delivery12>.txt, on its own branch.

Nothing here touches a worktree. The commit is built with git plumbing inside the repository that
already carries the remote credential (gor-capture-channel.py owns that transport, including the
scrubbed environment and GIT_TERMINAL_PROMPT=0, so a missing credential fails at once instead of
prompting), and the push is verified by reading the bytes back from the remote.

  python3 tools/install_receipt.py --repo <clone> --file <receipt.txt> [--branch install-receipts]

One line on stdout, exit 0: RECEIPT_ACK <commit> <path> <sha256>
One line on stdout, exit 1: RECEIPT_KEPT <reason>
The caller prints the owner-facing line and never fails an install on this result.
"""
import argparse
import hashlib
import importlib.util
import re
import tempfile
from pathlib import Path

BRANCH = 'install-receipts'
PREFIX = 'install-receipts/'
NAME = re.compile(r'[0-9a-f]{12}\.txt')
# The install time is the one line that may differ between two receipts for the same delivery: the
# same build installed twice must still resolve to the record that already exists, not to a conflict.
VOLATILE = re.compile(rb'^installed_at=.*\n', re.M)
CREDENTIAL = ('could not read username', 'authentication failed', 'invalid username or password',
              'permission denied', 'terminal prompts disabled', 'no such identity')


def channel_module():
    """The capture transport, imported by path: it is the only code that owns the credential."""
    here = Path(__file__).resolve()
    for candidate in (here.parent.parent / 'gor-capture-channel.py', here.with_name('gor-capture-channel.py')):
        if candidate.is_file():
            spec = importlib.util.spec_from_file_location('gor_capture_channel', candidate)
            module = importlib.util.module_from_spec(spec)
            spec.loader.exec_module(module)
            return module
    raise RuntimeError('gor-capture-channel.py not found above this tool')


def credential_reason(done):
    """The one reason worth naming: the remote refused us for lack of a usable credential."""
    text = (done.stderr or b'').decode('utf-8', 'replace').lower()
    return 'no push credential for origin' if any(marker in text for marker in CREDENTIAL) else ''


def remote_reason(chan):
    probe = chan.git('ls-remote', 'origin', check=False)
    if probe.returncode == 0:
        return ''
    return credential_reason(probe) or 'origin is not reachable from this clone'


def publish(chan, data, target, branch):
    """The commit that carries this receipt, building on the remote tip and verifying the readback."""
    try:
        tip = chan.fetch_tip(branch)
    except RuntimeError:
        raise RuntimeError(remote_reason(chan) or 'origin branch is unreadable')
    if tip:
        existing = chan.git('show', tip + ':' + target, check=False)
        if existing.returncode == 0:
            if VOLATILE.sub(b'', existing.stdout) != VOLATILE.sub(b'', data):
                raise RuntimeError('receipt path already holds different identity')
            return tip
    with tempfile.TemporaryDirectory() as work:
        env = chan.env.copy()
        env['GIT_INDEX_FILE'] = str(Path(work) / 'index')
        chan.git('read-tree', tip if tip else '--empty', env=env)
        blob = chan.git('hash-object', '-w', '--stdin', input=data).stdout.decode().strip()
        chan.git('update-index', '--add', '--cacheinfo', '100644,' + blob + ',' + target, env=env)
        tree = chan.git('write-tree', env=env).stdout.decode().strip()
        before = chan.git('ls-tree', '-r', '-z', tip).stdout if tip else b''
        after = chan.git('ls-tree', '-r', '-z', tree).stdout
        def entries(raw):
            return {x.split(b'\t', 1)[1]: x.split(b'\t', 1)[0] for x in raw.split(b'\0') if x}
        old, new = entries(before), entries(after)
        if set(new) - set(old) != {target.encode()} or set(old) - set(new) or any(new[k] != v for k, v in old.items()):
            raise RuntimeError('receipt tree guard failed')
        if new[target.encode()] != ('100644 blob ' + blob).encode():
            raise RuntimeError('receipt entry mode/blob mismatch')
        env.update(GIT_AUTHOR_NAME='gor-update', GIT_AUTHOR_EMAIL='gor-update@localhost',
                   GIT_COMMITTER_NAME='gor-update', GIT_COMMITTER_EMAIL='gor-update@localhost')
        args = ['commit-tree', tree] + (['-p', tip] if tip else [])
        commit = chan.git(*args, input=('install receipt ' + target + '\n').encode(), env=env).stdout.decode().strip()
        push = chan.git('push', 'origin', commit + ':refs/heads/' + branch, check=False)
        if push.returncode:
            raise RuntimeError(credential_reason(push) or 'origin refused the receipt push')
        ack = chan.fetch_tip(branch)
        if ack != commit:
            raise RuntimeError('origin did not accept the receipt commit')
        if chan.git('show', ack + ':' + target).stdout != data:
            raise RuntimeError('receipt readback bytes differ')
        return ack


def main(argv):
    parser = argparse.ArgumentParser()
    parser.add_argument('--repo', required=True)
    parser.add_argument('--file', required=True)
    parser.add_argument('--branch', default=BRANCH)
    args = parser.parse_args(argv[1:])
    try:
        receipt = Path(args.file)
        data = receipt.read_bytes()
        if not NAME.fullmatch(receipt.name):
            raise RuntimeError('receipt filename must be <delivery12>.txt')
        if not data.strip():
            raise RuntimeError('receipt is empty')
        if not Path(args.repo).is_dir():
            raise RuntimeError('no repository to publish from')
        chan = channel_module().Channel(args.repo)
        if chan.git('remote', 'get-url', 'origin', check=False).returncode:
            raise RuntimeError('no origin remote in the repository')
        commit = publish(chan, data, PREFIX + receipt.name, args.branch)
    except Exception as error:
        print('RECEIPT_KEPT ' + str(error))
        return 1
    print('RECEIPT_ACK ' + commit + ' ' + PREFIX + receipt.name + ' ' + hashlib.sha256(data).hexdigest())
    return 0


if __name__ == '__main__':
    raise SystemExit(main(__import__('sys').argv))

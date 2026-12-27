"""HeelKawn-owned CPU-only Ollama process. Never starts Studio or changes Windows.
Not a graphics-stability certificate. Explicit engineering use only while play is held.
"""
import contextlib
import json
import os
import subprocess
import time
import urllib.request
from pathlib import Path
from cpu_recovery_policy import BASE, HOST, server_environment, cpu_model_verified
import model_bridge as bridge

PORT = int(HOST.rsplit(':', 1)[1])

def get_json(path, timeout=3):
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    with opener.open(BASE + path, timeout=timeout) as response:
        return json.load(response)

def windows_listeners():
    """Use numeric addresses only, no DNS. Fail closed if ownership is unknown."""
    if os.name != 'nt':
        raise RuntimeError('Native CPU supervision currently requires Windows')
    result = subprocess.run(['netstat.exe', '-ano', '-p', 'tcp'], capture_output=True,
                            text=True, errors='replace', timeout=10, check=True)
    return parse_listeners(result.stdout)

def parse_listeners(text):
    owners = set()
    for line in text.splitlines():
        fields = line.split()
        if len(fields) < 5 or fields[0].upper() != 'TCP':
            continue
        local, remote, state, pid = fields[1:5]
        # Listening entries have an unspecified peer. Avoid depending on translated state names.
        if not local.endswith(':' + str(PORT)) or remote not in ('0.0.0.0:0', '[::]:0'):
            continue
        if not pid.isdigit():
            raise RuntimeError('Cannot establish CPU endpoint owner')
        owners.add((local, int(pid)))
    return owners

class ManagedCPU:
    def __init__(self, exe, *, owners=windows_listeners, read=get_json,
                 spawn=subprocess.Popen, clock=time.monotonic, sleep=time.sleep):
        self.exe = str(exe)
        self.owners, self.read, self.spawn = owners, read, spawn
        self.clock, self.sleep = clock, sleep
        self.process = None
        self.failed = False
        self.digest = None

    def check_owner(self):
        if self.failed or self.process is None or self.process.poll() is not None:
            raise RuntimeError('HeelKawn CPU session stopped; no fallback to GPU')
        if self.owners() != {(HOST, self.process.pid)}:
            raise RuntimeError('CPU endpoint ownership or loopback binding changed')

    def verify_loaded(self, *, allow_empty=False):
        self.check_owner()
        rows = self.read('/api/ps').get('models')
        if not isinstance(rows, list):
            raise RuntimeError('CPU residency cannot be verified')
        if not rows and allow_empty:
            return
        if len(rows) != 1:
            raise RuntimeError('Expected one resident CPU model')
        row = rows[0]
        if not cpu_model_verified(row) or row.get('name', row.get('model')) != bridge.MODEL or row.get('digest') != self.digest:
            raise RuntimeError('CPU residency or exact model identity not verified')

    def backend(self):
        session = self
        class SupervisedBackend(bridge.Backend):
            @classmethod
            def call(cls, path, payload=None, timeout=8):
                try:
                    session.check_owner()
                    if path == '/api/chat':
                        session.verify_loaded(allow_empty=True)
                    result = super().call(path, payload, timeout)
                    session.check_owner()
                    if path == '/api/chat':
                        session.verify_loaded()
                    return result
                except BaseException:
                    # Do not retry a timed-out or unverified model against another server.
                    session.failed = True
                    session.close()
                    raise
        return SupervisedBackend

    def start(self, *, deadline_seconds=30):
        if self.process is not None or self.failed:
            raise RuntimeError('CPU session is single-use')
        if self.owners():
            raise RuntimeError('Dedicated CPU port already in use; never reuse or stop an unrelated process')
        self.process = self.spawn([self.exe, 'serve'], env=server_environment(),
                                  stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                                  stderr=subprocess.DEVNULL)
        try:
            deadline = self.clock() + deadline_seconds
            while self.clock() < deadline:
                if self.process.poll() is not None:
                    raise RuntimeError('Dedicated Ollama process exited')
                listeners = self.owners()
                if listeners and listeners != {(HOST, self.process.pid)}:
                    raise RuntimeError('Dedicated port was claimed by another process or non-loopback listener')
                if listeners:
                    try:
                        tags = self.read('/api/tags')
                    except (OSError, ValueError):
                        self.sleep(.25)
                        continue
                    self.check_owner()
                    models = tags.get('models', [])
                    matches = [row for row in models if row.get('name') == bridge.MODEL]
                    if len(matches) != 1 or not isinstance(matches[0].get('digest'), str) or not matches[0]['digest']:
                        raise RuntimeError('Existing exact Qwen model not found; no download attempted')
                    self.digest = matches[0]['digest']
                    bridge.check_pin(self.digest)
                    self.verify_loaded(allow_empty=True)
                    return self.backend()
                self.sleep(.25)
            raise RuntimeError('Dedicated CPU server did not become ready')
        except BaseException:
            self.failed = True
            self.close()
            raise

    def close(self):
        proc, self.process = self.process, None
        if proc is not None and proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=5)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait(timeout=5)

    @contextlib.contextmanager
    def qualified(self):
        try:
            backend = self.start()
            digest = bridge.preflight(backend=backend)
            self.verify_loaded()
            if digest != self.digest:
                raise RuntimeError('Exact model identity changed during preflight')
            yield backend, digest
        finally:
            self.close()

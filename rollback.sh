#!/usr/bin/env bash
# NanoHPi: przywracanie pelnej kopii sprzed aktualizacji 1.5.
set -Eeuo pipefail
umask 077
[[ $EUID -eq 0 ]] || { echo 'BLAD: uruchom jako root.' >&2; exit 1; }
command -v python3 >/dev/null || { echo 'BLAD: brak python3.' >&2; exit 1; }
exec python3 - "$@" <<'PY'
import argparse
import ast
import base64
import datetime
import fcntl
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import signal
import stat
import subprocess
import sys
import tarfile
import tempfile
import time

ROOT = Path(os.environ.get('HAIERPI_ROOT') or '/')
OPT = ROOT / 'opt'
APP = OPT / 'haier'
CONFIG = OPT / 'config.ini'
BACKUPS = ROOT / 'var/backups/haierpi'
DROPIN = ROOT / 'etc/systemd/system/haier.service.d/20-haierpi-15.conf'
SERVICE = 'haier.service'


def say(message):
    print(message, flush=True)


def ctl(*args, check=True):
    p = subprocess.run(['systemctl', *args], text=True, stdout=subprocess.PIPE,
                       stderr=subprocess.PIPE)
    if check and p.returncode:
        raise RuntimeError('systemctl {}: {}'.format(' '.join(args), p.stderr.strip() or p.stdout.strip()))
    return p.stdout.strip()


def sha(path):
    h = hashlib.sha256()
    with path.open('rb') as f:
        for block in iter(lambda: f.read(1024 * 1024), b''):
            h.update(block)
    return h.hexdigest()


def version(data):
    tree = ast.parse(data)
    for node in tree.body:
        if isinstance(node, ast.Assign) and any(isinstance(t, ast.Name) and t.id == 'version' for t in node.targets):
            v = ast.literal_eval(node.value)
            if isinstance(v, str) and re.fullmatch(r'1\.(?:4\.5|5)(?:[ ._-]?(?:alpha|stable)\d*)?', v, re.I):
                return v
    raise ValueError('Nie rozpoznano wersji 1.4.5/1.5 w main.py.')


def regular(path):
    return path.is_file() and not path.is_symlink()


def snapshot_dropin():
    if DROPIN.is_symlink() or (DROPIN.exists() and not regular(DROPIN)):
        raise ValueError('Nietypowy plik systemd: ' + str(DROPIN))
    return DROPIN.read_bytes() if DROPIN.exists() else None


def metadata_path(path):
    return Path(str(path) + '.systemd.json')


def save_metadata(path, dropin):
    obj = {'schema': 1, 'archive_sha256': sha(path),
           'dropin_b64': None if dropin is None else base64.b64encode(dropin).decode('ascii')}
    target = metadata_path(path)
    with target.open('x', encoding='utf-8') as f:
        json.dump(obj, f)
        f.write('\n')


def write_dropin(data):
    if data is None:
        DROPIN.unlink(missing_ok=True)
    else:
        DROPIN.parent.mkdir(parents=True, exist_ok=True)
        fd, tmp = tempfile.mkstemp(prefix='.haierpi-rollback-', dir=DROPIN.parent)
        try:
            with os.fdopen(fd, 'wb') as f:
                f.write(data)
                os.fchmod(f.fileno(), 0o644)
            os.replace(tmp, DROPIN)
        finally:
            if os.path.exists(tmp):
                os.unlink(tmp)


def backup_version(path):
    with tarfile.open(path, 'r:gz') as tf:
        member = tf.getmember('haier/main.py')
        if not member.isfile() or member.size > 10 * 1024 * 1024:
            raise ValueError('Nieprawidlowy main.py')
        return version(tf.extractfile(member).read())


def inspect_archive(path):
    # GNU tar preserves executable bits, owners and venv symlinks. Validate
    # every member and prevent writes through any symlink in the archive.
    with tarfile.open(path, 'r:gz') as tf:
        members = {}
        size = 0
        for m in tf:
            p = PurePosixPath(m.name)
            if (p.is_absolute() or '..' in p.parts or '\\' in m.name or
                    not p.parts or (p.parts[0] != 'haier' and p.parts != ('config.ini',))):
                raise ValueError('Niedozwolona sciezka: ' + m.name)
            name = p.as_posix()
            if name in members or not (m.isfile() or m.isdir() or m.issym() or m.islnk()):
                raise ValueError('Niedozwolony lub powtorzony wpis: ' + m.name)
            members[name] = m
            size += m.size
        for name, m in members.items():
            for parent in PurePosixPath(name).parents:
                if parent.as_posix() in members and not members[parent.as_posix()].isdir():
                    raise ValueError('Sciezka przez plik lub link: ' + name)
            if m.islnk():
                target = PurePosixPath(m.linkname)
                linked = members.get(target.as_posix())
                if (target.is_absolute() or '..' in target.parts or not linked or not linked.isfile()):
                    raise ValueError('Nieprawidlowy hardlink: ' + name)
        for name in ('haier/main.py', 'haier/users.json', 'haier/env/pyvenv.cfg', 'config.ini'):
            if name not in members or not members[name].isfile():
                raise ValueError('Brak wymaganego pliku: ' + name)
        for name in ('haier', 'haier/templates', 'haier/static'):
            if name not in members or not members[name].isdir():
                raise ValueError('Brak katalogu: ' + name)
        if 'haier/env/bin/python' not in members:
            raise ValueError('Brak interpretera venv.')
        return size


def read_target_dropin(path, ver):
    side = metadata_path(path)
    if side.exists() or side.is_symlink():
        if not regular(side) or side.stat().st_uid != 0 or side.stat().st_mode & 0o022:
            raise ValueError('Nieprawidlowy plik metadanych.')
        meta = json.loads(side.read_text(encoding='utf-8'))
        if meta['schema'] != 1 or meta['archive_sha256'] != sha(path):
            raise ValueError('Niezgodna suma SHA-256 kopii.')
        val = meta['dropin_b64']
        return None if val is None else base64.b64decode(val, validate=True)
    say('UWAGA: starsza kopia bez metadanych systemd i SHA-256.')
    say('Opis uslugi zostanie odtworzony z wersji main.py; pozostale pliki systemd bez zmian.')
    # Existing updater overwrote only this drop-in. Never infer unrelated unit settings.
    return ('[Unit]\nDescription=HaierPi ' + ver + ' - heat-pump controller\n\n[Service]\nSyslogIdentifier=HaierPi\n').encode()


def prompt(message):
    with open('/dev/tty', 'w', encoding='utf-8') as output, open('/dev/tty', 'r', encoding='utf-8') as input_tty:
        output.write(message)
        output.flush()
        return input_tty.readline().strip()


def main():
    parser = argparse.ArgumentParser(description='NanoHPi: przywroc pelna kopie sprzed aktualizacji.')
    parser.add_argument('--list', action='store_true', help='tylko wyswietl dostepne kopie')
    parser.add_argument('--yes', action='store_true', help='potwierdz przywracanie wskazanej kopii')
    parser.add_argument('archive', nargs='?', help='nazwa kopii w /var/backups/haierpi')
    args = parser.parse_args()
    if args.yes and not args.archive:
        parser.error('--yes wymaga wskazania konkretnej kopii')
    if not BACKUPS.is_dir() or BACKUPS.is_symlink() or BACKUPS.stat().st_uid != 0 or BACKUPS.stat().st_mode & 0o022:
        raise ValueError('Brak katalogu kopii: ' + str(BACKUPS))
    # Lock shared with the updated installer. Never start a competing update.
    with (BACKUPS / '.operation.lock').open('a') as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise RuntimeError('Trwa inna aktualizacja/przywracanie NanoHPi.')
        candidates = []
        for path in sorted(BACKUPS.glob('HaierPi_*.tar.gz'), key=lambda p: p.name, reverse=True):
            if not regular(path) or path.stat().st_uid != 0 or path.stat().st_mode & 0o022:
                continue
            try:
                ver = backup_version(path)
            except Exception as exc:
                say('Pominieto {}: {}'.format(path.name, exc))
                continue
            candidates.append((path, ver))
        if not candidates:
            raise ValueError('Brak rozpoznanych kopii zgodnych z NanoHPi 1.4.5 / 1.5.')
        say('Dostepne kopie (wersja odczytana z main.py):')
        for i, (path, ver) in enumerate(candidates, 1):
            stamp = datetime.datetime.fromtimestamp(path.stat().st_mtime).strftime('%Y-%m-%d %H:%M:%S')
            say('{:2}. {:16} {}  {}'.format(i, ver, stamp, path.name))
        if args.list:
            return
        if args.archive:
            selected = Path(args.archive)
            if selected.is_absolute() and selected.parent != BACKUPS:
                raise ValueError('Wskaz kopie z katalogu ' + str(BACKUPS))
            if not selected.is_absolute() and selected.parent != Path('.'):
                raise ValueError('Podaj sama nazwe kopii.')
            matches = [(p, v) for p, v in candidates if p.name == selected.name]
            if not matches:
                raise ValueError('Nie znaleziono wskazanej kopii.')
            path, ver = matches[0]
        else:
            val = prompt('Wybierz numer kopii (0 = anuluj): ')
            if val in ('', '0'):
                say('Anulowano. Niczego nie zmieniono.')
                return
            if not val.isdigit() or not 1 <= int(val) <= len(candidates):
                raise ValueError('Nieprawidlowy wybor.')
            path, ver = candidates[int(val)-1]
        if not APP.is_dir() or APP.is_symlink() or not regular(CONFIG) or not regular(APP / 'main.py'):
            raise ValueError('Brak standardowej istniejacej instalacji /opt/haier i config.ini.')
        current_ver = version((APP / 'main.py').read_bytes())
        say('Obecna wersja: {}. Wybrana wersja: {}.'.format(current_ver, ver))
        say('Przywrocenie cofnie ustawienia, haslo, wykresy i historie energii do chwili wykonania kopii.')
        say('Obecna instalacja zostanie zachowana w osobnej kopii.')
        if not args.yes and prompt('Kontynuowac? [T/N]: ').lower() != 't':
            say('Anulowano. Niczego nie zmieniono.')
            return
        ctl('cat', SERVICE)
        original_dropin = snapshot_dropin()
        target_dropin = read_target_dropin(path, ver)
        need = inspect_archive(path)
        if shutil.disk_usage(OPT).free < need + 16 * 1024 * 1024:
            raise ValueError('Za malo wolnego miejsca na rozpakowanie kopii.')
        work = Path(tempfile.mkdtemp(prefix='.haierpi-rollback-', dir=OPT))
        stage = work / 'stage'
        stage.mkdir()
        old_app = work / 'old-haier'
        old_config = work / 'old-config.ini'
        keep_work = False
        stopped = False
        drop_changed = False
        was_active = ctl('is-active', SERVICE, check=False) == 'active'
        enabled = ctl('is-enabled', SERVICE, check=False)
        if enabled not in ('enabled', 'disabled'):
            shutil.rmtree(work)
            raise ValueError('Nietypowy stan autostartu: ' + enabled)
        try:
            say('Sprawdzam i rozpakowuje kopie do katalogu tymczasowego...')
            subprocess.run(['tar', '-xzf', str(path), '-C', str(stage), '--numeric-owner', '--same-permissions'], check=True)
            if version((stage / 'haier/main.py').read_bytes()) != ver:
                raise ValueError('Niezgodna wersja po rozpakowaniu.')
            save = BACKUPS / ('HaierPi_przed_rollback_' + datetime.datetime.now().strftime('%Y%m%d_%H%M%S') + '_' + str(os.getpid()) + '.tar.gz')
            stopped = True
            ctl('stop', SERVICE)
            say('Tworze kopie obecnej wersji: ' + str(save))
            try:
                subprocess.run(['tar', '-czf', str(save), '-C', str(OPT), 'haier', 'config.ini'], check=True)
                subprocess.run(['tar', '-tzf', str(save)], stdout=subprocess.DEVNULL, check=True)
                save_metadata(save, original_dropin)
            except BaseException:
                save.unlink(missing_ok=True)
                metadata_path(save).unlink(missing_ok=True)
                raise
            # Swap entire trees rather than overlaying 1.4.5 on top of 1.5.
            APP.rename(old_app)
            CONFIG.rename(old_config)
            (stage / 'haier').rename(APP)
            (stage / 'config.ini').rename(CONFIG)
            drop_changed = True
            write_dropin(target_dropin)
            ctl('daemon-reload')
            subprocess.run([str(APP / 'env/bin/python'), '-B', '-c', 'import PyHaier; import flask'], check=True)
            ctl('enable', SERVICE)
            ctl('start', SERVICE)
            time.sleep(3)
            if ctl('is-active', SERVICE, check=False) != 'active':
                raise RuntimeError('Przywrocona usluga nie jest aktywna.')
            say('Przywrocono wersje {}. Status uslugi: active.'.format(ver))
            say('Kopia przed przywracaniem: ' + str(save))
            say('Sprawdz pulpit i komunikacje z pompa. Odswiez przegladarke Ctrl+F5.')
        except BaseException:
            if stopped:
                say('BLAD: przywracam stan sprzed operacji...')
                try:
                    ctl('stop', SERVICE)
                    if old_app.exists():
                        if APP.exists():
                            APP.rename(work / 'failed-haier')
                        old_app.rename(APP)
                    if old_config.exists():
                        if CONFIG.exists():
                            CONFIG.rename(work / 'failed-config.ini')
                        old_config.rename(CONFIG)
                    if drop_changed:
                        write_dropin(original_dropin)
                    ctl('daemon-reload')
                    ctl('enable' if enabled == 'enabled' else 'disable', SERVICE)
                    if was_active:
                        ctl('start', SERVICE)
                    say('Odtworzono poprzednie pliki i ustawienia uslugi.')
                except BaseException as exc:
                    keep_work = True
                    say('UWAGA: automatyczne odtworzenie nie powiodlo sie: ' + str(exc))
                    say('Nie usuwaj katalogu ratunkowego: ' + str(work))
            raise
        finally:
            if not keep_work:
                shutil.rmtree(work)


def interrupted(signum, frame):
    raise KeyboardInterrupt('Przerwano sygnalem ' + str(signum))


signal.signal(signal.SIGTERM, interrupted)
try:
    main()
except (Exception, KeyboardInterrupt) as exc:
    say('BLAD: ' + str(exc))
    sys.exit(1)
PY

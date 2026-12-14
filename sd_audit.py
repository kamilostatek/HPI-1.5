#!/usr/bin/env python3
"""Read-only NanoHPi/DietPi SD measurement; no third-party packages."""
import argparse
import collections
import json
import os
import pathlib
import subprocess
import time

PROC = pathlib.Path('/proc')


def clean(value):
    return ''.join(c if c.isprintable() else '?' for c in str(value))[:120]


def snapshot(device):
    # Linux block stat sectors are always 512 bytes, not logical block size.
    disk = pathlib.Path('/sys/block', device, 'stat').read_text().split()
    processes = {}
    for p in PROC.iterdir():
        if not p.name.isdigit():
            continue
        try:
            stat = (p / 'stat').read_text()
            start = stat.rsplit(')', 1)[1].split()[19]
            name = clean((p / 'comm').read_text().strip())
            data = dict(line.split(':', 1) for line in (p / 'io').read_text().splitlines())
            written = int(data['write_bytes'])
            unit = ''
            for line in (p / 'cgroup').read_text().splitlines():
                path = line.split(':', 2)[-1]
                for part in reversed(path.split('/')):
                    if part.endswith('.service'):
                        unit = part
                        break
                if unit:
                    break
            # Identify the known standalone SUPLA logger even if started with
            # nohup. Never print command lines (they can contain credentials).
            try:
                cmd = (p / 'cmdline').read_bytes().lower()
                if b'supla_logger' in cmd:
                    name = 'supla_logger (' + name + ')'
                    if not unit or unit.startswith('user@'):
                        unit = 'SUPLA (standalone)'
            except OSError:
                pass
            if start != (p / 'stat').read_text().rsplit(')', 1)[1].split()[19]:
                continue
            processes[(p.name, start)] = (name, clean(unit or '(bez jednostki)'), written)
        except (OSError, KeyError, ValueError, IndexError):
            continue
    return int(disk[4]), int(disk[6])*512, processes


def journal_summary(start, end):
    count = collections.Counter()
    size = collections.Counter()
    try:
        with subprocess.Popen(['journalctl', '-b', '--since', '@'+str(int(start)), '--until', '@'+str(int(end)),
                               '-o', 'json', '--no-pager', '--quiet'], stdout=subprocess.PIPE,
                              stderr=subprocess.DEVNULL, text=True, errors='replace') as child:
            for line in child.stdout:
                try:
                    d = json.loads(line)
                    unit = d.get('_SYSTEMD_UNIT') or d.get('SYSLOG_IDENTIFIER') or '(inne)'
                    unit = clean(unit)
                    message = d.get('MESSAGE', '')
                    if isinstance(message, str):
                        length = len(message.encode('utf-8'))
                    elif isinstance(message, list):
                        length = len(message)
                    else:
                        length = 0
                    count[unit] += 1
                    size[unit] += length
                except (ValueError, TypeError, AttributeError):
                    continue
            if child.wait() != 0:
                print('Nie udalo sie odczytac Journala.')
                return
    except OSError:
        print('journalctl niedostepny.')
        return
    print('\n=== WPISY JOURNALA W OKRESIE POMIARU ===')
    print('Liczba wpisow | tresc MESSAGE [KB] | jednostka/identyfikator')
    for unit, n in count.most_common(30):
        print('%12d | %18.2f | %s' % (n, size[unit]/1000, unit))
    print('To wielkosc tresci logow, NIE fizyczne zapisy. Rotacja moze ukryc czesc wpisow.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('seconds', type=int, nargs='?', default=600)
    parser.add_argument('--device', default='mmcblk0')
    args = parser.parse_args()
    if args.seconds <= 0 or '/' in args.device or args.device in ('.','..'):
        parser.error('Podaj dodatni czas i nazwe urzadzenia blokowego.')
    if os.geteuid() != 0:
        parser.error('Uruchom jako root, aby odczytac liczniki wszystkich procesow.')
    print('Pomiar %s przez %d s. Bez zapisu plikow i restartowania uslug.' % (args.device,args.seconds), flush=True)
    start_wall = time.time()
    start = time.monotonic()
    ops1, d1, p1 = snapshot(args.device)
    time.sleep(args.seconds)
    ops2, d2, p2 = snapshot(args.device)
    elapsed = time.monotonic()-start
    end_wall = time.time()
    if d2 < d1 or ops2 < ops1:
        raise SystemExit('Liczniki dysku zostaly zresetowane, pomiar niewazny.')
    factor = 86400/elapsed/1e6
    print('\n=== KARTA SD ===')
    print('Czas: %.1f s | operacje zapisu: %d | zapis: %.3f MB | prognoza: %.2f MB/dobe' % (elapsed,ops2-ops1,(d2-d1)/1e6,(d2-d1)*factor))
    groups = collections.Counter()
    rows = []
    for key, (name, unit, value) in p2.items():
        if key not in p1:
            continue
        delta = value - p1[key][2]
        if delta < 0:
            continue
        # Include active services even if their measured delta is zero.
        groups[unit] += delta
        if delta or 'supla' in name.lower() or any(x in unit.lower() for x in ('wifi','wlan','diag','supla','haier','journal')):
            rows.append((delta, int(key[0]), name, unit))
    print('\n=== BEZPOSREDNIE ZAPISY WG PROCESOW ===')
    print('PID    | MB w pomiarze | MB/dobe    | nazwa | jednostka')
    for delta,pid,name,unit in sorted(rows,reverse=True):
        print('%6d | %13.3f | %10.2f | %s | %s' % (pid,delta/1e6,delta*factor,name,unit))
    print('\n=== BEZPOSREDNIE ZAPISY WG JEDNOSTEK ===')
    print('MB w pomiarze | MB/dobe    | jednostka')
    for unit,delta in groups.most_common():
        if delta or any(x in unit.lower() for x in ('wifi','wlan','diag','supla','haier','journal')):
            print('%13.3f | %10.2f | %s' % (delta/1e6,delta*factor,unit))
    print('\nUwaga: /proc/PID/io obejmuje write_bytes procesow obecnych w obu probkach,')
    print('nie jest pomiarem fizycznej NAND ani pelnym rozliczeniem dysku.')
    print('Krotko zyjace procesy pomiedzy probkami moga nie zostac uwzglednione.')
    print('Journald moze zapisac dane w imieniu innej uslugi; nie dodawaj jego zapisow do tresci logow.')
    journal_summary(start_wall,end_wall)
    print('\n=== USLUGI DIAGNOSTYCZNE / SUPLA (nazwy jednostek) ===')
    try:
        output = subprocess.run(['systemctl','list-units','--type=service','--all','--plain','--no-legend','--no-pager'], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, check=False)
        for line in output.stdout.splitlines():
            parts=line.split()
            if parts and any(x in parts[0].lower() for x in ('wifi','wlan','diag','supla','monitor','watchdog')):
                print(clean(parts[0]), ' '.join(parts[1:4]))
    except OSError:
        pass


if __name__ == '__main__':
    main()

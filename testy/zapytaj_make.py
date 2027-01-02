"""Pytania o konfiguracje budowania zadawane samemu make (bez czytania plikow make jako tekstu)."""
import functools
import os
import pathlib
import re
import subprocess

KORZEN = pathlib.Path(__file__).resolve().parents[1]


def _make(*args):
    # Bez zmiennych odziedziczonych po nadrzednym make: liczy sie konfiguracja domyslna.
    env = {k: v for k, v in os.environ.items() if k not in ('MAKEFLAGS', 'MFLAGS', 'MAKELEVEL')}
    return subprocess.run(['make', '-C', str(KORZEN), '--no-print-directory', *args],
                          capture_output=True, text=True, env=env)


def zmienna(nazwa):
    r = _make('-s', 'print-' + nazwa)
    r.check_returncode()
    return r.stdout.rstrip('\n')


@functools.lru_cache(maxsize=None)
def _baza():
    return _make('-qp').stdout


def reguly(cel):
    return re.findall(r'(?m)^' + re.escape(cel) + r':(?!=)(.*)$', _baza())


def istnieje(cel):
    return bool(reguly(cel))


def zaleznosci(cel):
    return ' '.join(reguly(cel)).split()


def polecenia(cel, *zmienne):
    r = _make('-n', '-B', cel, *zmienne)
    r.check_returncode()
    return r.stdout

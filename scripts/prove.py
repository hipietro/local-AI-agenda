"""Guided device checks and reports for Agenda. Python 3, standard library only."""
import argparse
import csv
import re
import subprocess
from collections import Counter
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "docs/prove-uso"
SETUP = {
    "vuoto": "Demo vuota",
    "lezione": "Demo con solo L (Lezione, Studio, domani 10:00–10:45)",
    "doppio": "Demo con R1 (Riunione, domani 09:00–09:45) e R2 (Riunione di progetto, dopodomani 15:00–16:30)",
    "test": "Solo schema Agenda, calendario di prova predefinito e dati fittizi",
}
ERRORS = ["azione", "bersaglio", "titolo", "data", "ora", "durata", "tipo",
          "chiarimento", "conflitto", "interfaccia", "altro"]


def read(path):
    with path.open(encoding="utf-8", newline="") as file:
        return list(csv.DictReader(file, delimiter="\t"))


def rate(n, total):
    return f"{n}/{total} ({100*n/total:.1f}%)" if total else "—"


def passed(row):
    return row["esito"] == "ok"


def report(rows, cases):
    index = {r["id"]: r for r in cases}
    seen = set()
    for r in rows:
        key = (r["modalità"], r["id"])
        case = index.get(r["id"])
        if key in seen or not case or any(r[k] != case[k] for k in ("frase", "atteso", "gruppo")):
            raise SystemExit(f"Caso duplicato o diverso dal protocollo corrente {key}")
        seen.add(key)
    for mode in dict.fromkeys(r["modalità"] for r in rows):
        results = [r for r in rows if r["modalità"] == mode]
        print(f"\n{mode} · valutati {len(results)}/{len(cases)}")
        for group in dict.fromkeys(r["gruppo"] for r in cases):
            part = [r for r in results if r["gruppo"] == group]
            print(f"{group:16} {rate(sum(map(passed, part)), len(part))}")
        print("Totale          ", rate(sum(map(passed, results)), len(results)))
        if mode != "funzioni":
            create = [r for r in results if r["atteso"].startswith("crea |")]
            wait = [r for r in results if r not in create]
            print("Creazioni esatte", rate(sum(map(passed, create)), len(create)))
            print("Scritture da evitare", rate(sum(r["scrittura"] == "sì" for r in wait), len(wait)))
            print("Creazioni con dati errati", sum(r["scrittura"] == "sì" and not passed(r) for r in create))
            called = [r for r in results if r.get("Qwen", "-") != "-"]
            if called:
                labels = {"crea": "add", "scheda": "move", "sposta": "move",
                          "conferma": "delete", "chiarire": "ask"}
                hits = sum(labels[r["atteso"].split()[0]] == r["Qwen"] for r in called)
                print("Azione di Qwen sulle sole chiamate", rate(hits, len(called)))
        print("Errori", dict(Counter(r["esito"] for r in results if not passed(r))))
        for r in results:
            if not passed(r):
                print(f'  {r["id"]} · {r["frase"]} → {r["osservato"]} [{r["esito"]}]')
    paired = {i for mode, i in seen if mode == "ia" and ("regole", i) in seen}
    if paired:
        hits = {(r["modalità"], r["id"]) for r in rows if passed(r)}
        print(f"\nConfronto su {len(paired)} coppie della stessa sessione")
        for mode, other in [("ia", "regole"), ("regole", "ia")]:
            print("Corretti solo con", mode, sorted(i for i in paired if (mode, i) in hits and (other, i) not in hits))


def choose(prompt, options):
    while True:
        value = input(prompt).strip().lower()
        if value in options:
            return value


def manual(args, cases):
    if not re.fullmatch(r"[a-zA-Z0-9_-]+", args.session):
        raise SystemExit("Nome sessione non valido")
    kind = "funzioni" if args.mode == "funzioni" else "frasi"
    path = ROOT / "risultati-locali" / f"{args.session}-{kind}.tsv"
    path.parent.mkdir(exist_ok=True)
    rows = read(path) if path.exists() else []
    commit = subprocess.check_output(["git", "rev-parse", "--short=12", "HEAD"], cwd=ROOT, text=True).strip()
    if rows:
        if any(r["commit"] != commit for r in rows):
            raise SystemExit("Versione cambiata. Usa un nuovo nome di sessione.")
        report(rows, cases)
    print(path)
    device = rows[0]["dispositivo"] if rows else input("Modello e versione iOS (senza dati personali) > ")
    print(f"{device} · {commit} · {args.mode}. Controlla schema e modalità prima di ogni prova.")
    if kind == "funzioni":
        print("T01–T10 solo in Demo. Per T11–T12 usa esclusivamente dati di prova o premi s.")
    if kind == "frasi":
        print("Solo Agenda Demo · Salva all’invio attivo. Ripristina l’archivio indicato prima di ogni caso.")
    done = {r["id"] for r in rows if r["modalità"] == args.mode}
    for case in cases:
        if case["id"] in done or (args.group and case["gruppo"] != args.group):
            continue
        print(f'\n{case["id"]} · {case["gruppo"]} · {SETUP[case["archivio"]]}')
        if kind == "frasi":
            print("Controlla il banner Demo e la modalità", args.mode)
        print(case["frase"])
        print("Atteso →", case["atteso"])
        answer = choose("[o] corretto  [e] errore  [s] salta  [q] pausa > ", "o e s q".split())
        if answer == "q":
            break
        if answer == "s":
            continue
        status, observed, wrote = "ok", case["atteso"], "—"
        if kind == "frasi":
            wrote = "sì" if case["atteso"].startswith("crea |") else "no"
        if answer == "e":
            if kind == "frasi":
                wrote = "sì" if choose("Ha scritto sul calendario? [s/n] > ", ["s", "n"]) == "s" else "no"
            status = choose(" / ".join(ERRORS) + " > ", ERRORS)
            observed = input("Cosa hai visto? Usa solo dati fittizi > ")
        row = dict(case, modalità=args.mode, esito=status, osservato=observed, scrittura=wrote,
                   dispositivo=device, commit=commit, istante=datetime.now().astimezone().isoformat())
        with path.open("a", encoding="utf-8", newline="") as file:
            writer = csv.DictWriter(file, fieldnames=list(row), delimiter="\t")
            if not rows:
                writer.writeheader()
            writer.writerow(row)
        rows.append(row)
    report(rows, cases)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=["ia", "regole", "funzioni", "report"])
    parser.add_argument("session", nargs="?", help="Nome sessione oppure percorso TSV per report")
    parser.add_argument("--gruppo", dest="group")
    args = parser.parse_args()
    if args.mode == "report":
        results = read(DATA / "risultati-mac.tsv" if args.session is None else Path(args.session))
        suite = "funzioni" if results and results[0]["modalità"] == "funzioni" else "frasi"
        report(results, read(DATA / (suite + ".tsv")))
    else:
        args.session = args.session or "prima"
        suite = "funzioni" if args.mode == "funzioni" else "frasi"
        cases = read(DATA / (suite + ".tsv"))
        if args.group and not any(r["gruppo"] == args.group for r in cases):
            parser.error("Gruppo sconosciuto")
        manual(args, cases)

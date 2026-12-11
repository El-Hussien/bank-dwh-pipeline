#!/usr/bin/env python3
"""
Generate a SYNTHETIC dataset that mimics the Berka banking data: same 8 files, same
column layout, same file format (';' delimited, quoted text, YYMMDD dates) and EXACTLY
the same row counts, so the pipeline's row-count reconciliation can run unchanged in CI.

It also reproduces the quirks found while profiling the real data:
  * three kinds of "empty" code (quoted "", whitespace-only, and NULL)
  * '?' placeholders in one district
  * Czech codes, women's birth numbers (month + 50), VYBER used as a transaction type
  * a running balance that does not always move by the amount (~1% of rows, interest credits)

The data is random and deterministic (fixed seed). It is NOT real bank data.

Usage:  python ci/generate_sample_data.py [output_dir]      (default: data/raw/berka)
"""
import datetime as dt
import random
import sys
from pathlib import Path

OUT = Path(sys.argv[1] if len(sys.argv) > 1 else "data/raw/berka")
N = {"district": 77, "account": 4500, "client": 5369, "card": 892,
     "loan": 682, "order": 6471, "trans": 1_056_320}

rng = random.Random(2026)
EOL = "\r\n"
FIRST, LAST = dt.date(1993, 1, 1), dt.date(1998, 12, 31)


def q(s):
    return '"%s"' % s


def ymd(d):
    return d.strftime("%y%m%d")


def money(cents):
    sign = "-" if cents < 0 else ""
    return "%s%d.%02d" % (sign, abs(cents) // 100, abs(cents) % 100)


def write(name, lines):
    with open(OUT / name, "w", newline="") as f:
        f.write(EOL.join(lines) + EOL)


OUT.mkdir(parents=True, exist_ok=True)

# ---- district -------------------------------------------------------------------------
regions = ["Prague", "central Bohemia", "south Bohemia", "west Bohemia",
           "north Bohemia", "east Bohemia", "south Moravia", "north Moravia"]
rows = ["A1;A2;A3;A4;A5;A6;A7;A8;A9;A10;A11;A12;A13;A14;A15;A16"]
for i in range(1, N["district"] + 1):
    placeholder = i == 69
    rows.append(";".join([
        str(i), q("District %d" % i), q(regions[i % len(regions)]),
        str(rng.randint(40_000, 1_200_000)), str(rng.randint(0, 90)), str(rng.randint(0, 40)),
        str(rng.randint(0, 10)), str(rng.randint(0, 3)), str(rng.randint(1, 11)),
        "%.1f" % rng.uniform(30, 100), str(rng.randint(8_000, 13_000)),
        "?" if placeholder else "%.2f" % rng.uniform(0.2, 9), "%.2f" % rng.uniform(0.2, 9),
        str(rng.randint(80, 170)), "?" if placeholder else str(rng.randint(500, 90_000)),
        str(rng.randint(500, 99_000))]))
write("district.asc", rows)

# ---- account --------------------------------------------------------------------------
acc_ids = [100 + i * 7 for i in range(N["account"])]
acc_open = {a: FIRST + dt.timedelta(days=rng.randint(0, 1800)) for a in acc_ids}
freq = rng.choices(["POPLATEK MESICNE", "POPLATEK TYDNE", "POPLATEK PO OBRATU"], [4167, 240, 93], k=N["account"])
rows = ['"account_id";"district_id";"frequency";"date"']
for a, f in zip(acc_ids, freq):
    rows.append("%d;%d;%s;%s" % (a, rng.randint(1, N["district"]), q(f), ymd(acc_open[a])))
write("account.asc", rows)

# ---- client + disp (one disposition per client: owners first, then disponents) ---------
rows = ['"client_id";"birth_number";"district_id"']
drows = ['"disp_id";"client_id";"account_id";"type"']
for c in range(1, N["client"] + 1):
    month = rng.randint(1, 12) + (50 if rng.random() < 0.49 else 0)      # women: month + 50
    rows.append('%d;%s;%d' % (c, q("%02d%02d%02d" % (rng.randint(11, 87), month, rng.randint(1, 28))),
                              rng.randint(1, N["district"])))
    if c <= N["account"]:
        drows.append('%d;%d;%d;"OWNER"' % (c, c, acc_ids[c - 1]))
    else:
        drows.append('%d;%d;%d;"DISPONENT"' % (c, c, rng.choice(acc_ids)))
write("client.asc", rows)
write("disp.asc", drows)

# ---- card -----------------------------------------------------------------------------
rows = ['"card_id";"disp_id";"type";"issued"']
for i, d in enumerate(rng.sample(range(1, N["client"] + 1), N["card"])):
    issued = FIRST + dt.timedelta(days=rng.randint(300, 2000))
    rows.append('%d;%d;%s;%s 00:00:00' % (i + 1, d, q(rng.choices(["classic", "junior", "gold"], [659, 145, 88])[0]), ymd(issued)))
write("card.asc", rows)

# ---- loan -----------------------------------------------------------------------------
rows = ['"loan_id";"account_id";"date";"amount";"duration";"payments";"status"']
for i, idx in enumerate(rng.sample(range(N["account"]), N["loan"])):
    a = acc_ids[idx]
    d = min(acc_open[a] + dt.timedelta(days=rng.randint(30, 400)), LAST)
    amount = rng.randint(4_000, 590_000)
    dur = rng.choice([12, 24, 36, 48, 60])
    rows.append('%d;%d;%s;%d;%d;%.2f;%s' % (4959 + i, a, ymd(d), amount, dur,
                                            amount / dur * rng.uniform(1.0, 1.15),
                                            q(rng.choices("ABCD", [203, 31, 403, 45])[0])))
write("loan.asc", rows)

# ---- order (blank k_symbol is a single space, as in the real data) --------------------
rows = ['"order_id";"account_id";"bank_to";"account_to";"amount";"k_symbol"']
banks = ["AB", "CD", "EF", "GH", "IJ", "KL", "MN", "OP", "QR", "ST", "UV", "WX", "YZ"]
for i in range(N["order"]):
    ks = rng.choices(["SIPO", " ", "UVER", "POJISTNE", "LEASING"], [3502, 1379, 717, 532, 341])[0]
    rows.append('%d;%d;%s;%s;%s;%s' % (29401 + i, rng.choice(acc_ids), q(rng.choice(banks)),
                                       q("%08d" % rng.randint(1, 99_999_999)),
                                       money(rng.randint(10_000, 900_000)), q(ks)))
write("order.asc", rows)

# ---- trans: exactly N["trans"] rows, consistent running balance ------------------------
weights = [rng.random() + 0.2 for _ in range(N["account"])]
counts = [max(2, int(N["trans"] * w / sum(weights))) for w in weights]
diff, i = N["trans"] - sum(counts), 0
while diff != 0:                              # adjust so the total is exact
    j = i % N["account"]
    if diff > 0:
        counts[j] += 1; diff -= 1
    elif counts[j] > 2:
        counts[j] -= 1; diff += 1
    i += 1

ids = list(range(690_000, 690_000 + N["trans"]))
rng.shuffle(ids)                              # trans_id is not chronological in the real data
rows = ['"trans_id";"account_id";"date";"type";"operation";"amount";"balance";"k_symbol";"bank";"account"']
n = 0
for a, cnt in zip(acc_ids, counts):
    d, bal = acc_open[a], 0
    max_step = max(1, int(2 * (LAST - d).days / cnt))
    for k in range(cnt):
        d = min(d + dt.timedelta(days=rng.randint(0, max_step)), LAST)
        r, applied, bank, acct = rng.random(), True, "", ""
        if k == 0:
            typ, op, ks, sign, amt = "PRIJEM", "VKLAD", '""', 1, rng.randint(10_000, 500_000)
        elif r < 0.173:                       # interest credit: no operation; sometimes not applied to balance
            typ, op, ks, sign, amt = "PRIJEM", "", '"UROK"', 1, rng.randint(100, 8_000)
            applied = rng.random() >= 0.06
        elif r < 0.235:
            typ, op, ks, sign, amt = "PRIJEM", "PREVOD Z UCTU", rng.choice(['""', '"DUCHOD"', '" "']), 1, rng.randint(10_000, 900_000)
        elif r < 0.383:
            typ, op, ks, sign, amt = "PRIJEM", "VKLAD", '""', 1, rng.randint(10_000, 900_000)
        elif r < 0.790:
            typ, op, ks, sign, amt = "VYDAJ", "VYBER", rng.choice(['""', '""', '" "', ""]), -1, rng.randint(10_000, 600_000)
        elif r < 0.975:
            typ, op, ks, sign, amt = "VYDAJ", "PREVOD NA UCET", rng.choice(['"SIPO"', '"UVER"', '"POJISTNE"', '"SLUZBY"', '" "', '""']), -1, rng.randint(5_000, 500_000)
        elif r < 0.9985:
            typ, op, ks, sign, amt = "VYBER", "VYBER", '""', -1, rng.randint(10_000, 600_000)
        elif r < 0.9992:
            typ, op, ks, sign, amt = "VYDAJ", "VYBER KARTOU", '""', -1, rng.randint(5_000, 300_000)
        else:
            typ, op, ks, sign, amt = "VYDAJ", "PREVOD NA UCET", '"SANKC. UROK"', -1, rng.randint(100, 8_000)
        if op in ("PREVOD NA UCET", "PREVOD Z UCTU"):
            bank, acct = q(rng.choice(banks)), q("%08d" % rng.randint(1, 99_999_999))
        if applied:
            bal += sign * amt
        rows.append('%d;%d;%s;%s;%s;%s;%s;%s;%s;%s' % (ids[n], a, ymd(d), q(typ), q(op), money(amt), money(bal), ks, bank, acct))
        n += 1
assert n == N["trans"]
write("trans.asc", rows)

# ---- self-check: line count (minus header) must equal the intended row count ----------
for name, key in [("district", "district"), ("account", "account"), ("client", "client"), ("disp", "client"),
                  ("card", "card"), ("loan", "loan"), ("order", "order"), ("trans", "trans")]:
    with open(OUT / (name + ".asc"), newline="") as f:
        lines = sum(1 for _ in f) - 1
    assert lines == N[key], (name, lines, N[key])
    print("%-9s %9d rows" % (name, lines))

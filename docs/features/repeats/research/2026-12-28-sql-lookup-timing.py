"""Synthetic timing of three ways to find a scanned code in a phone's stored
records, on SQLite with the app's storage shape (one JSON text per record,
rows embedded in a list). Invented values only. Laptop timing, not a phone.

A: SQL over the documents (json_each on the repeat's path), no index.
B: a derived index table (record, row, value) with an index on value,
   rebuilt for one record on its save (delete + insert from json_each).
Prints medians of repeated runs, in milliseconds.
"""
import json
import random
import sqlite3
import statistics
import string
import sys
import time

random.seed(7)


def code(i):
    # A normalized bale label, about 60 characters, as the spec's D1 stores.
    sscc = f"0697332539{i:08d}"
    return f"(00){sscc}(02)06973325391877(10)YE522545(11)251200(37)50"


def record(rec_id, rows, start):
    data = {
        "_status": "COMPLETED",
        "movement": random.choice(["receive", "return"]),
        "note": "".join(random.choices(string.digits, k=4)),
        "transactions": [
            {
                "_id": f"{rec_id}{r:016d}"[:26],
                "_index": r + 1,
                "_parentId": rec_id,
                "_submissionUid": rec_id,
                "barcode": code(start + r),
                "quantity": 50,
                "entry": "scanned",
            }
            for r in range(rows)
        ],
    }
    return json.dumps(data, separators=(",", ":"))


def build(records, rows):
    db = sqlite3.connect(":memory:")
    db.execute(
        "CREATE TABLE data_instances (id TEXT PRIMARY KEY, form_template TEXT,"
        " deleted INTEGER, form_data TEXT)"
    )
    db.execute(
        "CREATE TABLE row_codes (record TEXT, row_id TEXT, path TEXT,"
        " value TEXT)"
    )
    db.execute("CREATE INDEX row_codes_value ON row_codes(value)")
    db.execute("CREATE INDEX row_codes_record ON row_codes(record)")
    n = 0
    for i in range(records):
        rid = f"R{i:010d}"
        db.execute(
            "INSERT INTO data_instances VALUES (?, 'form', 0, ?)",
            (rid, record(rid, rows, n)),
        )
        n += rows
    reindex_all(db)
    db.commit()
    return db, n


REINDEX_ONE = (
    "INSERT INTO row_codes "
    "SELECT r.id, json_extract(t.value, '$._id'), 'transactions.barcode',"
    " json_extract(t.value, '$.barcode') "
    "FROM data_instances r, json_each(r.form_data, '$.transactions') t "
    "WHERE r.id = ?"
)


def reindex_all(db):
    db.execute("DELETE FROM row_codes")
    db.execute(
        "INSERT INTO row_codes "
        "SELECT r.id, json_extract(t.value, '$._id'), 'transactions.barcode',"
        " json_extract(t.value, '$.barcode') "
        "FROM data_instances r, json_each(r.form_data, '$.transactions') t"
    )


def timed(fn, runs=15):
    out = []
    for _ in range(runs):
        t = time.perf_counter()
        fn()
        out.append((time.perf_counter() - t) * 1000)
    return statistics.median(out)


def main():
    shapes = [(8, 20), (48, 20), (275, 20), (2009, 20), (275, 200), (50, 500)]
    print("records rows | A: all codes of the form (load once) | A: one code"
          " | B: one code (indexed) | B: reindex one record on save"
          " | B: backfill all")
    for records, rows in shapes:
        db, total = build(records, rows)
        probe = code(total // 2)
        load_all = lambda: db.execute(
            "SELECT json_extract(t.value, '$.barcode') FROM data_instances r,"
            " json_each(r.form_data, '$.transactions') t"
            " WHERE r.form_template = 'form' AND r.deleted = 0"
            " AND json_extract(r.form_data, '$.movement') = 'receive'"
        ).fetchall()
        one_a = lambda: db.execute(
            "SELECT r.id FROM data_instances r,"
            " json_each(r.form_data, '$.transactions') t"
            " WHERE r.form_template = 'form' AND r.deleted = 0"
            " AND json_extract(t.value, '$.barcode') = ?",
            (probe,),
        ).fetchall()
        one_b = lambda: db.execute(
            "SELECT c.record FROM row_codes c JOIN data_instances r"
            " ON r.id = c.record WHERE c.value = ? AND r.deleted = 0",
            (probe,),
        ).fetchall()
        target = f"R{records // 2:010d}"

        def reindex_one():
            db.execute("DELETE FROM row_codes WHERE record = ?", (target,))
            db.execute(REINDEX_ONE, (target,))

        backfill = lambda: reindex_all(db)
        print(
            f"{records:>7} {rows:>4} | {timed(load_all):8.2f} |"
            f" {timed(one_a):8.2f} | {timed(one_b):8.3f} |"
            f" {timed(reindex_one):8.3f} | {timed(backfill, 5):8.2f}"
        )
    print("sqlite", sqlite3.sqlite_version, "python", sys.version.split()[0])


main()

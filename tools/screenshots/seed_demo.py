#!/usr/bin/env python3
"""Siembra datos ficticios de demostración en una copia de gymlog.sqlite.

Uso: seed_demo.py <gymlog.sqlite>
Requiere que la app ya haya cargado el catálogo (se abrió al menos una vez).
Las fechas son relativas a hoy para que el calendario de calor se vea vivo.
"""
import random
import sqlite3
import sys
import time
from datetime import datetime, timedelta

db = sqlite3.connect(sys.argv[1])
db.execute("PRAGMA foreign_keys=ON")
for t in ("set_entry", "workout_exercise", "workout", "profile"):
    db.execute(f"DELETE FROM {t}")
db.execute("DELETE FROM gym")
db.execute("DELETE FROM exercise WHERE source='custom'")
db.execute("INSERT INTO gym(id,name,unit) VALUES (1,'Gimnasio Central','kg')")
db.execute("INSERT INTO profile(id,name,photo_path) VALUES (1,'Carlos',NULL)")


def ex(name):
    r = db.execute("SELECT id FROM exercise WHERE name=? LIMIT 1", (name,)).fetchone()
    if not r:
        raise SystemExit(f"falta en el catálogo: {name}")
    return r[0]


# (ejercicio, peso inicial kg, incremento por semana, series, reps)
PUSH = [("Barbell Bench Press - Medium Grip", 60, 1.25, 4, 8),
        ("Standing Military Press", 35, 1.0, 3, 10),
        ("Pushups", None, 0, 3, 15)]
PULL = [("Barbell Deadlift", 80, 2.5, 3, 5),
        ("Pullups", None, 0, 4, 8),
        ("Dumbbell Bicep Curl", 12, 0.5, 3, 12)]
LEGS = [("Barbell Squat", 70, 2.5, 4, 8),
        ("Leg Press", 120, 5, 3, 12),
        ("Plank", None, 0, 3, 1)]
PLAN = [PUSH, PULL, LEGS]
SLOTS = [("madrugada", 5), ("manana", 9), ("tarde", 17), ("noche", 20)]

rnd = random.Random(7)
today = datetime.now().replace(hour=0, minute=0, second=0, microsecond=0)
weeks = 12
n = 0
for d in range(weeks * 7, -1, -1):
    day = today - timedelta(days=d)
    # 4 días por semana con algo de azar; hoy no entrena y los 3 días previos sí (racha visible)
    if d == 0 or (d > 3 and (day.weekday() in (2, 5, 6) or rnd.random() < 0.12)):
        continue
    slot, hour = SLOTS[1] if rnd.random() < 0.55 else SLOTS[2] if rnd.random() < 0.7 else SLOTS[3]
    when = day.replace(hour=hour, minute=rnd.randint(0, 50))
    ts = int(when.timestamp())
    cur = db.execute("INSERT INTO workout(date,time_slot,gym_id,notes,finished_at) VALUES (?,?,1,NULL,?)",
                     (ts, slot, ts + 3600))
    wid = cur.lastrowid
    week = (weeks * 7 - d) // 7
    for pos, (name, w0, inc, sets, reps) in enumerate(PLAN[n % 3]):
        weid = db.execute("INSERT INTO workout_exercise(workout_id,exercise_id,position) VALUES (?,?,?)",
                          (wid, ex(name), pos)).lastrowid
        for i in range(sets):
            kg = None if w0 is None else round((w0 + inc * week) / 1.25) * 1.25
            r = reps if kg is None and name != "Plank" else reps - (1 if i == sets - 1 and rnd.random() < .4 else 0)
            if name == "Plank":
                r = 45 + 5 * (week // 3)
            db.execute("INSERT INTO set_entry(workout_exercise_id,idx,reps,weight_kg,entered_weight,entered_unit)"
                       " VALUES (?,?,?,?,?,?)", (weid, i, r, kg, kg, None if kg is None else "kg"))
    n += 1
db.commit()
print("entrenamientos sembrados:", n)

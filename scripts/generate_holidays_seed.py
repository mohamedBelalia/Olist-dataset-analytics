import csv
from datetime import date, timedelta
from pathlib import Path

import holidays

YEARS = [2016, 2017, 2018]
OUTPUT = Path("seeds/seed_holidays.csv")


def nth_weekday(year: int, month: int, weekday: int, n: int) -> date:
    first = date(year, month, 1)
    offset = (weekday - first.weekday()) % 7
    return first + timedelta(days=offset + 7 * (n - 1))


def commercial_events(year: int) -> list[tuple[date, str]]:
    # Black Friday = the day after US Thanksgiving (4th Thursday of November)
    black_friday = nth_weekday(year, 11, 3, 4) + timedelta(days=1)
    return [
        (nth_weekday(year, 5, 6, 2), "Mother's Day"),        # 2nd Sunday of May
        (date(year, 6, 12), "Valentine's Day (Dia dos Namorados)"),
        (nth_weekday(year, 8, 6, 2), "Father's Day"),        # 2nd Sunday of August
        (black_friday, "Black Friday"),
        (black_friday + timedelta(days=3), "Cyber Monday"),
    ]


rows = []
for d, name in holidays.Brazil(years=YEARS, language="en_US").items():
    rows.append((d, name, "public_holiday"))
for year in YEARS:
    for d, name in commercial_events(year):
        rows.append((d, name, "commercial_event"))

rows.sort()
with OUTPUT.open("w", newline="", encoding="utf-8") as f:
    writer = csv.writer(f)
    writer.writerow(["holiday_date", "holiday_name", "event_type"])
    for d, name, event_type in rows:
        writer.writerow([d.isoformat(), name, event_type])

print(f"{OUTPUT}: {len(rows)} rows")

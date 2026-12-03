import json
import os
from datetime import datetime

CONFIG_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "config.json")

with open(CONFIG_FILE) as f:
    CONFIG = json.load(f)

if CONFIG["run"]["forecast_date"] == "today":
    FORECAST_DATE = datetime.now()
else:
    FORECAST_DATE = datetime.strptime(CONFIG["run"]["forecast_date"], "%Y%m%d")


def path(key):
    return CONFIG["paths"][key].format(date=FORECAST_DATE.strftime("%Y%m%d"))

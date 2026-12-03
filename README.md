# Heat-Stress Forecast Tools

First release of a heat-stress forecasting tool for the Greater Horn of Africa,
developed and tested using ECMWF open-data medium-range forecasts under the PASSAGE
Project at ICPAC.

The heat stress forecasting tool has been rigorously tested using 80 years of
historical ERA5 reanalysis data to evaluate its performance across a wide range
of climate conditions and extreme heat events. This extensive historical assessment
has helped verify the robustness of the methodology, ensure the reliability of the
forecast products, and build confidence in its application for operational heat stress
monitoring and early warning over the Greater Horn of Africa.

The pipeline downloads ECMWF IFS open-data forecasts, derives the meteorological
inputs required by the forecasting system, computes gridded **daytime and nighttime WBGT**
with the Liljegren et al. (2008) method, and produces weekly heat-stress summary
and operational category maps.

> **New (October 2026): high-resolution 0.1° (~9 km) forecasts.** On
> 20 October 2026 ECMWF released its IFS open-data forecasts at 0.1° resolution,
> free for public use under CC BY 4.0
> ([announcement](https://www.ecmwf.int/en/forecasts/datasets/open-data)).
> The tool has been upgraded to use this data and downloads it by default. Users
> who want to continue with the 0.25° version can switch with one setting in
> [`config.json`](config.json) (`"resolution": "0p25"`). See [`NEWS.md`](NEWS.md)
> for details.

> **New (December 2026): one settings file.** All user settings (forecast date,
> time zone, domain, shapefiles, resolution, folders and map options) are now in
> [`config.json`](config.json), set up by default for the Greater Horn of Africa.
> The scripts no longer need editing; see [Configuration](#configuration).

> Maintained by the IGAD Climate Prediction and Applications Centre (**ICPAC**).

---

## Contents

| File | Role |
|------|------|
| `config.json` | **User settings** for all stages: forecast date, time zone, domain, shapefiles, resolution, folders, map options |
| `config.py` | Reads `config.json` for the scripts below |
| `download_ecmwf_open-data_forecast.py` | Download ECMWF open-data surface GRIB2 fields (0.1° or 0.25°) per forecast step |
| `preproc_ecmwf2wbgt.py` | Build the continuous 6-hourly WBGT input fields (day/night: T, RH, wind, pressure, radiation) |
| `calc_spatial_WBGT_forecast.py` | Compute gridded daytime/nighttime WBGT (driver script) |
| `wbgt_functions.py` | WBGT library for solver |
| `postproc_WBGT_weekly_forecast.py` | Weekly summary maps + operational heat-stress category maps |
| `environment.yml` | Reproducible conda environment (`heat-stress`) |
| `NEWS.md` | Change log : notable updates, newest first |

---

## How it works

```mermaid
flowchart TD
    A[ECMWF open-data<br/>IFS 0.1 or 0.25 deg GRIB2] -->|download_ecmwf_open-data_forecast.py| B[ecmwf_forecasts_YYYYMMDD/]
    B -->|preproc_ecmwf2wbgt.py| C[ecmwf_forecasts4wbgt_YYYYMMDD.nc]
    C -->|calc_spatial_WBGT_forecast.py| D[WBGT_forecast_output_YYYY-MM-DD.nc]
    D -->|postproc_WBGT_weekly_forecast.py| E[Weekly forecast PNG maps in plots/]
```

**Forecast design.** ECMWF open data are published at 3-hourly steps out to 144 h
and 6-hourly steps from 150–360 h. The pre-processor combines these into a
**continuous 6-hourly series (0-360 h)**, pairing the interval maximum/minimum
2 m temperatures with matching humidity so that WBGT can be computed separately
for the **hot (daytime)** and **cool (nighttime)** part of each 6-hour window.

---

## Installation

### Clone the repository using Git

If you have Git installed, clone the repository with:

```bash
git clone https://github.com/tamiratB/heat-stress-forecast-tool.git
```

### Download the repository as a ZIP file

If you prefer not to use Git, you can download the latest version of the repository as a ZIP archive:

```text
https://github.com/tamiratB/heat-stress-forecast-tool/archive/refs/heads/main.zip
```

Alternatively, on the GitHub repository page, this page, click **Code** (top right green icon) then click **Download ZIP** to download the latest source code.

---

Once you have cloned the repository or extracted the ZIP archive, follow the steps below.

Requires [conda](https://docs.conda.io/) (Miniconda/Miniforge). All versions are
pinned in `environment.yml` for reproducibility.

```bash
# navigate to the project directory
cd heat-stress-forecast-tool

# create the environment
conda env create -f environment.yml

# activate it
conda activate heat-stress
```

For headless / server runs (saving figures without a display):

```bash
export MPLBACKEND=Agg
```

**Admin boundary shapefiles** are required by the post-processing step (to mask
and clip maps to the region of interest). They are not bundled here. Set
`admin0_shapefile` / `admin1_shapefile` in `config.json` to your own shapefiles
(default: `../../data/shapefiles/gha/gha_admin0.shp` and `..._admin1.shp`).

---

## Configuration

All user settings live in [`config.json`](config.json); the scripts themselves
do not need editing. Relative paths are resolved from the folder you run the
scripts in. The default setup is for the **Greater Horn of Africa (GHA)**:

```json
{
  "run": {
    "forecast_date": "today",
    "init_time": "00",
    "timezone_offset_hours": 3
  },
  "domain": {
    "lat_min": -12.5,
    "lat_max": 23.5,
    "lon_min": 21,
    "lon_max": 52,
    "admin0_shapefile": "../../data/shapefiles/gha/gha_admin0.shp",
    "admin1_shapefile": "../../data/shapefiles/gha/gha_admin1.shp"
  },
  "download": {
    "resolution": "0p1",
    "source": "ecmwf"
  },
  "paths": {
    "grib_dir": "ecmwf_forecasts_{date}",
    "wbgt_input": "ecmwf_forecasts4wbgt_{date}.nc",
    "forecast_dir": "forecasts",
    "plot_dir": "plots"
  },
  "postproc": {
    "variables": ["WBGT_tmax", "WBGT_tmin"],
    "threshold_degC": 29.0,
    "categories": [
      {"name": "Low",       "upper": 25, "advice": "normal activity",      "color": "#4daf4a"},
      {"name": "Moderate",  "upper": 28, "advice": "stay hydrated",        "color": "#ffff33"},
      {"name": "High",      "upper": 30, "advice": "limit exertion",       "color": "#ff7f00"},
      {"name": "Very high", "upper": 32, "advice": "curtail outdoor work", "color": "#e41a1c"},
      {"name": "Extreme",   "upper": 60, "advice": "avoid outdoor work",   "color": "#7f0000"}
    ],
    "dpi": 200
  }
}
```

| Setting | Default | Meaning |
|---------|---------|---------|
| `run.forecast_date` | `"today"` | Forecast date to download and process: `"today"` or a fixed date `"YYYYMMDD"` to re-run a past forecast |
| `run.init_time` | `"00"` | Forecast initialization time (UTC) |
| `run.timezone_offset_hours` | `3` | Hours added to UTC to get local time for daily maxima and week boundaries (3 = East Africa Time) |
| `domain.lat_min` / `lat_max` / `lon_min` / `lon_max` | `-12.5` / `23.5` / `21` / `52` | Region cut from the global forecast and shown on the maps (Greater Horn of Africa) |
| `domain.admin0_shapefile` | `../../data/shapefiles/gha/gha_admin0.shp` | Outer boundary used to mask and clip the maps |
| `domain.admin1_shapefile` | `../../data/shapefiles/gha/gha_admin1.shp` | Boundaries drawn on the maps |
| `download.resolution` | `"0p1"` | `"0p1"` (0.1°, ~9 km) or `"0p25"` (0.25°, ~28 km) |
| `download.source` | `"ecmwf"` | `"ecmwf"`, or a cloud copy: `"aws"`, `"azure"`, `"google"` |
| `paths.grib_dir` | `ecmwf_forecasts_{date}` | Folder for downloaded GRIB2 files (`{date}` becomes YYYYMMDD) |
| `paths.wbgt_input` | `ecmwf_forecasts4wbgt_{date}.nc` | Pre-processed WBGT input file |
| `paths.forecast_dir` | `forecasts` | Folder for the WBGT forecast NetCDF |
| `paths.plot_dir` | `plots` | Folder for the PNG maps |
| `postproc.variables` | `["WBGT_tmax", "WBGT_tmin"]` | Daytime and/or nighttime WBGT to map |
| `postproc.threshold_degC` | `29.0` | Threshold for the exceedance-frequency map |
| `postproc.categories` | 5 bands | Heat-stress bands: `name`, `upper` limit (°C), `advice`, `color`. The WBGT ranges in the legend are built from the `upper` limits |
| `postproc.dpi` | `200` | Resolution of the saved PNG maps |

Map gridline labels are placed automatically to suit the domain.

**Using another region.** Change the four `domain` limits and point
`admin0_shapefile` / `admin1_shapefile` at shapefiles covering the same region.
Adjust `timezone_offset_hours` if the region is not in UTC+3.

---

## Usage

Run the four stages in order. Each stage uses the forecast date from
`config.json` (`"today"` by default), so a same-day run chains automatically.

### 1. Download ECMWF open-data forecasts

```bash
python download_ecmwf_open-data_forecast.py
```

Downloads the run set by `run.init_time` (**00 UTC** by default) at the
resolution set by `download.resolution`:

| `resolution` | Grid | Notes |
|--------------|------|-------|
| `"0p1"` | **0.1°** (~9 km) | Default. Available from 20 October 2026, published about 2 h after the 0.25° data. |
| `"0p25"` | 0.25° (~28 km) | Original resolution. Smaller files, faster WBGT computation. |

Files go to `./ecmwf_forecasts_YYYYMMDD/` as per-step GRIB2 files
(`2t, 2d, 10u, 10v, sp, ssrd` at all steps; `mx2t3/mn2t3` at 3-hourly steps,
`mx2t6/mn2t6` at 6-hourly steps). Re-running skips files already present and
retries transient network failures. *Requires an internet connection.* ECMWF
keeps only the 12 most recent runs (about 2–3 days) online, so only recent
dates can be downloaded.

The script uses the ECMWF open-data API client (`ecmwf-opendata`), which is
installed automatically with the conda environment. ECMWF allows anonymous
access to its open forecast data. However, for improved reliability and a better
quality of service, it is recommended that you register for an ECMWF account
and obtain an API key by following the instructions provided in the ECMWF API
documentation:
[ECMWF API Client GitHub repository](https://github.com/ecmwf/ecmwf-opendata)
and [ECMWF Web API documentation](https://www.ecmwf.int/en/computing/software/ecmwf-web-api).
If the ECMWF portal is busy, set `download.source` to `"aws"`, `"azure"` or
`"google"` to use one of ECMWF's cloud copies.

> **Switching resolution?** Both resolutions save to the same
> `ecmwf_forecasts_YYYYMMDD/` folder and skip files that already exist. Delete
> that folder before re-downloading a date at the other resolution, otherwise
> 0.1° and 0.25° steps will be mixed.

### 2. Build the WBGT input fields
```bash
python preproc_ecmwf2wbgt.py
```
Reads the GRIB2 files and writes `ecmwf_forecasts4wbgt_YYYYMMDD.nc` a 6-hourly
dataset of `t2max, t2min, d2m, rh_tmax, rh_tmin, U, sp, ssrd` (times in UTC).

### 3. Compute WBGT
```bash
python calc_spatial_WBGT_forecast.py
```
Runs the main solver twice (warm and cool extreme) and writes
`forecasts/WBGT_forecast_output_YYYY-MM-DD.nc` with:
`WBGT_tmax`, `WBGT_tmin` (daytime / nighttime WBGT, °C) and the components
`Tw_tmax, Tg_tmax, Tw_tmin, Tg_tmin`.

### 4. Weekly forecast post-processing & generate maps
```bash
python postproc_WBGT_weekly_forecast.py
```
Produces, for **Week 1** and **Week 2** of the forecast, into `plots/`:
- **Summary** (`plots/*_weekly_forecast_summary_*.png`) average of the daily maxima,
  weekly maximum WBGT, and frequency of WBGT above a threshold.
- **Category** (`plots/*_weekly_forecast_categories_*.png`) the weekly peak WBGT
  classified into operational heat-stress bands with work/rest guidance.

The variables, threshold, heat-stress bands, domain, shapefiles and time zone
are set in `config.json` (see *Configuration*). Weeks are derived automatically
from the forecast date.

---

## Example output

Weekly heat-stress maps produced by `postproc_WBGT_weekly_forecast.py`
(Greater Horn of Africa, sample run). Each **summary** figure shows, per forecast
week, the average of the daily maxima, the weekly maximum WBGT, and the frequency
of threshold exceedance; each **category** figure classifies the weekly peak WBGT
into operational heat-stress bands with work/rest guidance.

**Daytime Stress**

![Daytime weekly WBGT summary](examples/daytime_weekly_summary.png)
![Daytime weekly WBGT heat-stress categories](examples/daytime_weekly_categories.png)

**Nighttime Stress**

![Nighttime weekly WBGT summary](examples/nighttime_weekly_summary.png)
![Nighttime weekly WBGT heat-stress categories](examples/nighttime_weekly_categories.png)

## Scientific method & citation

WBGT is computed with the physically based model of:

> Liljegren, J. C., Carhart, R. A., Lawday, P., Tschopp, S., & Sharp, R. (2008).
> *Modeling the Wet Bulb Globe Temperature Using Standard Meteorological
> Measurements.* Journal of Occupational and Environmental Hygiene, 5(10),
> 645–655. https://doi.org/10.1080/15459620802310770

Outdoor WBGT = 0.7·Tw + 0.2·Tg + 0.1·Ta, where Tw is the natural wet-bulb
temperature and Tg the black-globe temperature.

---

## Data source and attribution (ECMWF open data)

This software uses forecast data from the **ECMWF open dataset (real-time
forecasts)**, produced by the European Centre for Medium-Range Weather Forecasts
(ECMWF) with the Integrated Forecasting System (IFS).

- **Source:** ECMWF https://www.ecmwf.int/en/forecasts/datasets/open-data
- **Resolution:** 0.1° (~9 km, published from 20 October 2026) or 0.25°,
  depending on `download.resolution` in `config.json`. Both come from the same IFS
  high-resolution forecast.
- **Licence:** Creative Commons Attribution 4.0 International (**CC BY 4.0**)
https://creativecommons.org/licenses/by/4.0/

In accordance with the CC BY 4.0 terms, when you redistribute this data or any
product derived from it (including the maps produced here) you must:

1. **Give appropriate credit** to ECMWF as the source of the original data.
2. **Provide a link to the licence** (CC BY 4.0).
3. **Indicate if changes were made** the products in this repository are
   *derived* from ECMWF open data (temporal recombination, unit conversion, and
   computation of WBGT and derived statistics).

Suggested attribution statement:

> Contains modified ECMWF open data (real-time forecasts), © ECMWF, licensed
> under CC BY 4.0. WBGT products derived by ICPAC.

**Disclaimer (ECMWF).** ECMWF does not accept any liability whatsoever for any
error or omission in the data, their availability, or for any loss or damage
arising from their use. ECMWF does not endorse this application or its outputs.

---

## License

This software is released under a **custom license based on the MIT License**,
with a **mandatory attribution requirement** and a disclaimer of responsibility,
see the [`LICENSE`](LICENSE) file for the full text. You are free to use, copy,
modify, and distribute it, provided the conditions below are met.

> Note: the license covers **this software only**. The ECMWF forecast data it
> consumes is licensed separately under CC BY 4.0 (see *Data source and
> attribution* above).

### Mandatory acknowledgement of ICPAC

Any **use, adaptation, or distribution** of this heat-stress forecast system - in
whole or in part, including any forecast products, maps, or other outputs it
generates **must** give clear and visible acknowledgement to the **IGAD Climate
Prediction and Applications Centre (ICPAC)** as its originator. A statement
substantially in the following form satisfies this requirement:

> Heat-stress forecast system developed by the IGAD Climate Prediction and
> Applications Centre (ICPAC).

### Use at your own responsibility

The software and any forecasts, maps, or other outputs it produces are provided
**"as is"** and are used **entirely at the user's own risk and responsibility**.
ICPAC makes no warranty as to the accuracy, reliability, or fitness of the
software or its outputs for any purpose and **accepts no responsibility or
liability** for any loss or damage arising from their use.

## Acknowledgements

- **ICPAC** IGAD Climate Prediction and Applications Centre for developing and
  maintaining the heat-stress forecast system.
- **CLARE** This work was carried out with financial support from the UK Government's Foreign, Commonwealth & Development Office and the International Development Research Centre, Ottawa, Canada as part of the Climate Adaptation and Resilience Program (CLARE).
- **PASSAGE** This output is part of the PASSAGE Project, funded as part of CLARE.
- **ECMWF** for providing open-access real-time forecast data.

## Contact



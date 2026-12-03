# NEWS

Notable changes to the **Heat-Stress Forecast Tools**.
Newest entries first. Dates are release/commit dates (EAT).

---

## 2026-12-03 — User settings moved to `config.json`; one download script

### Added

- **`config.json` holds all user settings** in one place, so the scripts no
  longer need editing: forecast date, initialization time, time-zone offset,
  domain extent, admin shapefiles, download resolution and source, folder and
  file names, and the post-processing variables, threshold, heat-stress bands
  and figure dpi. See *Configuration* in the README.
- **Re-run a past forecast** by setting `run.forecast_date` to `"YYYYMMDD"`
  (default `"today"`). All four stages read the same setting.
- `config.py` reads `config.json` for every stage.

### Changed

- **One download script again.** `download_ecmwf_open-data_forecast_0p10.py`
  and `download_ecmwf_open-data_forecast_0p25.py` are merged into
  `download_ecmwf_open-data_forecast.py`; `download.resolution` (`"0p1"` or
  `"0p25"`) picks the data. `run_heatStress.sh` calls the merged script.
- **Domain extent is defined once.** Pre-processing and post-processing both
  read it from `config.json`, so the cut-out region and the map extent can no
  longer disagree.
- **Heat-stress legend ranges are generated** from the band `upper` limits
  instead of being typed separately, so changing a band updates its legend
  label too.
- **Map gridline labels follow the domain.** Positions were fixed for the
  Greater Horn of Africa; they are now placed every 10° (or 20° for domains
  wider than 40°) inside the configured extent. Greater Horn maps are
  unchanged.

### Fixed

- The pre-processed file's `source` attribute always said "0.25 deg"; it now
  reports the grid spacing of the data actually processed.

---

## 2026-10-22 — Upgrade to ECMWF high-resolution (0.1°, ~9 km) open data

On **20 October 2026** ECMWF began publishing its IFS real-time open-data
forecasts at **0.1° resolution**, alongside the existing 0.25° product. The
0.1° fields come from the same ~9 km high-resolution forecast and are free for
public use under the same **CC BY 4.0** licence (see the
[ECMWF open-data announcement](https://www.ecmwf.int/en/forecasts/datasets/open-data)).
The heat-stress forecast tool has been upgraded to use this high-resolution
data, giving roughly 6× more grid cells over the Greater Horn of Africa and
sharper detail along coasts, lake shores and highland–lowland gradients.

### Added

- **New 0.1° download script, `download_ecmwf_open-data_forecast_0p10.py`.**
  Downloads the 00 UTC IFS high-resolution surface forecast at 0.1° from ECMWF
  open data. It is the 0.25° script with one setting changed (`resol="0p1"`):
  it uses the same `ecmwf-opendata` client, the same parameters and steps
  (`2t, 2d, 10u, 10v, sp, ssrd` at every step; `mx2t3/mn2t3` to 144 h,
  `mx2t6/mn2t6` from 150 to 360 h), the same skip-if-present and
  retry-on-failure behaviour, and the same output layout
  (`ecmwf_forecasts_YYYYMMDD/ECMWF_sfc_YYYYMMDDHH_SSS.grib2`).
- Because the output layout is unchanged, `preproc_ecmwf2wbgt.py`,
  `calc_spatial_WBGT_forecast.py` and `postproc_WBGT_weekly_forecast.py` run
  unchanged on the 0.1° grid.

### Changed

- **Download scripts renamed by resolution.** The original
  `download_ecmwf_open-data_forecast.py` is now
  `download_ecmwf_open-data_forecast_0p25.py`, alongside the new
  `download_ecmwf_open-data_forecast_0p10.py`. Update any scheduled jobs or
  wrapper scripts that call the old name.

### Unchanged

- **The 0.25° download script is kept.** `download_ecmwf_open-data_forecast_0p25.py`
  is retained for users who prefer to continue with the 0.25° data (smaller
  files, faster WBGT computation, continuity with earlier forecasts).
- Downstream stages, variable names and output file names are the same for
  both resolutions. The 22 October 2026 run was processed end-to-end on the
  0.1° grid.

### Notes

- **Run timing.** ECMWF publishes the 0.1° data about two hours after the
  0.25° data, so schedule 0.1° downloads correspondingly later.
- **Data source.** Both scripts download from the ECMWF open-data portal
  (`source='ecmwf'`). The portal limits simultaneous connections; if it is
  busy, set `source` to `'aws'`, `'azure'` or `'google'` to use one of the
  cloud copies instead.
- **Client version.** 0.1° downloads were tested with `ecmwf-opendata` 0.3.35.
- **Use one resolution per forecast date.** Both scripts write to the same
  `ecmwf_forecasts_YYYYMMDD/` folder and skip files that already exist, so
  running both on the same day would mix 0.25° and 0.1° steps. Remove the
  folder before switching resolution for a given date.
- **Compute and storage.** The 0.1° grid has about 6× more points than the
  0.25° grid; expect larger GRIB/NetCDF files and longer WBGT computation.
- ECMWF's real-time archive holds only the 12 most recent forecast runs
  (about 2–3 days), so both scripts can only fetch recent dates.
- Attribution requirements are unchanged: credit ECMWF, link the CC BY 4.0
  licence, and state that the products are derived.

---

## 2026-08-03 — Weekly post-processing: day+night in one run, redesigned category legend

All changes in `postproc_WBGT_weekly_forecast.py`. No other pipeline stage is
affected, and output file names are unchanged.

### Added

- **Daytime and nighttime are post-processed in a single run.** The `VAR`
  setting is replaced by `VARIABLES = ["WBGT_tmax", "WBGT_tmin"]`; the script
  loops over both and writes all four figures per forecast date. Remove an
  entry to process one variable alone. A variable missing from the input file
  is reported and skipped instead of raising.
- **Single source of truth for the heat-stress bands.** A new `CATEGORIES`
  table holds `(class name, WBGT range, advisory, colour)` per band, with an
  assertion that it stays in step with `CAT_BOUNDS`.

### Changed

- **Category map legend redesigned for briefing use.** The vertical colorbar
  now carries the class names only (*Low → Extreme*), and a horizontal legend
  below the panels pairs each colour with its WBGT range and recommended
  action (`< 25 °C - normal activity`...`≥ 32 °C - avoid outdoor work`),
  arranged on two rows with a bold title.
- **Colorbar geometry follows the maps.** Its box is read back from the panel
  bounding box after a first draw, so it spans exactly the panel height and
  tracks the right-hand panel's edge. It stays correct when `EXTENT`, the
  figure size, or the number of weeks changes.
- Figure code refactored into `plot_summary()` and `plot_categories()`, using
  explicit `fig.*` calls and closing each figure after saving.

### Fixed

- **Week 1 spanned eight days instead of seven.** `week1_end` used
  `timedelta(days=7)` against an inclusive date slice. Week 1 is now day 0–6
  and Week 2 day 7–13, so both weeks are seven days and no day falls between
  them. *Behaviour change:* Week 1's mean-of-daily-maxima now averages seven
  days, and its weekly maximum no longer includes the day that moved into
  Week 2.
- Removed the superseded legend block on the category figure: a duplicated
  colorbar, a sixth phantom advisory label with no matching colour, and a
  second legend of transparent patches that never rendered.

### Notes

- The category maps classify the **weekly maximum** WBGT — the single hottest
  6-hourly window of the week per grid cell — not the weekly average. This is
  deliberately worst-case for advisory use; the summary figure's *(maximum)*
  column shows the same field on a continuous scale.
- Both variables still share the 23–33 °C colour scale in the summary figure
  so daytime and nighttime panels can be compared directly.

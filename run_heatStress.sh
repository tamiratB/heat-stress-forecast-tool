#!/bin/bash

cd "/home/s2s/heatStress/"
source /home/s2s/miniforge3/etc/profile.d/conda.sh
conda activate

#=========================================================
# Configuration
#=========================================================
MAX_RETRIES=5
RETRY_DELAY=30

LOGDIR="logs"
mkdir -p "$LOGDIR"

LOGFILE="/home/s2s/heatStress/${LOGDIR}/pipeline_$(date +%Y%m%d_%H%M%S).log"

SRC_DIR="/home/s2s/heatStress/forecasts"
DEST_DIR="/home/forecast/SharedData/heatStress"

# Directory containing downloaded ECMWF files
DOWNLOAD_DIR="/home/s2s/heatStress"

# Pattern of downloaded file(s)
DOWNLOAD_PATTERN="ecmwf_forecasts4wbgt_*.nc"

#=========================================================
# Logging
#=========================================================
log() {
    echo "[$(date '+%F %T')] $1" | tee -a "$LOGFILE"
}

trap 'log "Pipeline interrupted."; exit 1' SIGINT SIGTERM

#=========================================================
# Execute command with retries
#=========================================================
run_with_retry() {

    local cmd="$1"
    local attempt=1

    while [ $attempt -le $MAX_RETRIES ]; do

        log "----------------------------------------------------"
        log "Running: $cmd"
        log "Attempt ${attempt}/${MAX_RETRIES}"
        log "----------------------------------------------------"

        eval "$cmd" >>"$LOGFILE" 2>&1
        status=$?

        if [ $status -eq 0 ]; then
            log "SUCCESS"
            return 0
        fi

        log "FAILED (exit code $status)"

        if [ $attempt -lt $MAX_RETRIES ]; then
            log "Retrying in ${RETRY_DELAY} seconds..."
            sleep $RETRY_DELAY
        fi

        ((attempt++))
    done

    log "ERROR: '$cmd' failed after ${MAX_RETRIES} attempts."
    return 1
}

#=========================================================
# Main pipeline
#=========================================================
START=$(date +%s)

attempt=1

while [ $attempt -le $MAX_RETRIES ]; do

    log "===================================================="
    log "Pipeline attempt ${attempt}/${MAX_RETRIES}"
    log "===================================================="

    #-----------------------------------------------------
    # Remove any previous download
    #-----------------------------------------------------
    rm -f "${DOWNLOAD_DIR}/${DOWNLOAD_PATTERN}"

    #-----------------------------------------------------
    # Download
    #-----------------------------------------------------
    if ! run_with_retry "python download_ecmwf_open-data_forecast.py"; then
        exit 1
    fi

    #-----------------------------------------------------
    # Preprocess
    #-----------------------------------------------------
    if run_with_retry "python preproc_ecmwf2wbgt.py"; then
        log "Preprocessing successful."
        break
    fi

    log "Preprocessing failed."
    log "Deleting downloaded ECMWF files and restarting..."

    rm -f "${DOWNLOAD_DIR}/${DOWNLOAD_PATTERN}"

    ((attempt++))

    if [ $attempt -le $MAX_RETRIES ]; then
        sleep $RETRY_DELAY
    fi
done

if [ $attempt -gt $MAX_RETRIES ]; then
    log "Pipeline failed after ${MAX_RETRIES} complete download/preprocess attempts."
    exit 1
fi

#---------------------------------------------------------
# WBGT calculation
#---------------------------------------------------------
run_with_retry "python calc_spatial_WBGT_forecast.py" || exit 1

#=========================================================
# Copy newest forecast
#=========================================================
LATEST_FILE=$(find "$SRC_DIR" -maxdepth 1 -type f -printf "%T@ %p\n" \
    | sort -nr | head -1 | cut -d' ' -f2-)

if [ -z "$LATEST_FILE" ]; then
    log "ERROR: No forecast files found."
    exit 1
fi

log "Latest forecast:"
log "  $LATEST_FILE"

cp -f "$LATEST_FILE" "$DEST_DIR/" >>"$LOGFILE" 2>&1 || {
    log "ERROR: Failed to copy forecast."
    exit 1
}

log "Forecast copied to:"
log "  $DEST_DIR/$(basename "$LATEST_FILE")"

#---------------------------------------------------------
# Clean up downloaded ECMWF files
#---------------------------------------------------------
rm -f "${DOWNLOAD_DIR}/${DOWNLOAD_PATTERN}"

#=========================================================
# Finished
#=========================================================
END=$(date +%s)
ELAPSED=$((END-START))

log "===================================================="
log "Pipeline completed successfully."
log "Elapsed time: ${ELAPSED} seconds"
log "Log file: ${LOGFILE}"
log "===================================================="

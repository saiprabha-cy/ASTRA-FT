#!/usr/bin/env bash
set -Eeuo pipefail

cd "$(dirname "$0")/../.."

RUN="asic/openlane/runs/ASTRA_FT_DAY1_REPAIR_20261130_124004"

PDK_ROOT="$(
    sed -n 's/.*"PDK_ROOT":[[:space:]]*"\([^"]*\)".*/\1/p' \
        "$RUN/13-openroad-floorplan/config.json" | head -n 1
)"

[[ -d "$PDK_ROOT" ]] || {
    echo "ERROR: PDK_ROOT not found: $PDK_ROOT"
    exit 1
}

LIB_ROOT="$PDK_ROOT/sky130A/libs.ref/sky130_fd_sc_hd"

TECH_LEF="$LIB_ROOT/techlef/sky130_fd_sc_hd__nom.tlef"
CELL_LEF="$LIB_ROOT/lef/sky130_fd_sc_hd.lef"

# Use the actual Sky130 standard-cell Liberty at the matching SS corner.
LIBERTY="$LIB_ROOT/lib/sky130_fd_sc_hd__ss_100C_1v60.lib"

ODB="$RUN/final/odb/astra_ft_system.odb"
SDC="$RUN/final/sdc/astra_ft_system.sdc"
SPEF="$RUN/final/spef/max/astra_ft_system.max.spef"

TCL="$PWD/scripts/advanced/open_astra_ft_gui.tcl"

echo "=================================================="
echo " ASTRA-FT OPENROAD GUI LAUNCHER"
echo "=================================================="

for file in "$TECH_LEF" "$CELL_LEF" "$LIBERTY" \
            "$ODB" "$SDC" "$SPEF" "$TCL"; do
    [[ -f "$file" ]] || {
        echo "ERROR: Required file missing: $file"
        exit 1
    }
done

grep -q 'sky130_fd_sc_hd__inv_2' "$LIBERTY" || {
    echo "ERROR: Required inv_2 cell missing from Liberty"
    exit 1
}

echo
echo "========== VERIFIED INPUTS =========="
echo "Technology LEF: $TECH_LEF"
echo "Cell LEF:       $CELL_LEF"
echo "Liberty:        $LIBERTY"
echo "Final ODB:      $ODB"
echo "Final SDC:      $SDC"
echo "Final SPEF:     $SPEF"

echo
echo "========== STARTING OPENROAD GUI =========="

docker run --rm \
    -e DISPLAY="${DISPLAY:-:0}" \
    -e WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-0}" \
    -e XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp}" \
    -e TECH_LEF="/pdk/sky130A/libs.ref/sky130_fd_sc_hd/techlef/sky130_fd_sc_hd__nom.tlef" \
    -e CELL_LEF="/pdk/sky130A/libs.ref/sky130_fd_sc_hd/lef/sky130_fd_sc_hd.lef" \
    -e LIBERTY="/pdk/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__ss_100C_1v60.lib" \
    -e ODB_FILE="/work/$ODB" \
    -e SDC_FILE="/work/$SDC" \
    -e SPEF_FILE="/work/$SPEF" \
    -v "$PWD:/work:ro" \
    -v "$PDK_ROOT:/pdk:ro" \
    -v /tmp/.X11-unix:/tmp/.X11-unix \
    -v /mnt/wslg:/mnt/wslg \
    ghcr.io/efabless/openlane2:2.3.10 \
    openroad -gui -threads 2 /work/scripts/advanced/open_astra_ft_gui.tcl

# ============================================================
# ASTRA-FT FINAL ROUTED DATABASE - OPENROAD GUI
# Read-only inspection
# ============================================================

puts "\n=============================================="
puts " ASTRA-FT FINAL DATABASE INSPECTION"
puts "=============================================="

# Validate all input files.
foreach variable {
    TECH_LEF
    CELL_LEF
    LIBERTY
    ODB_FILE
    SDC_FILE
    SPEF_FILE
} {
    if {![info exists ::env($variable)]} {
        error "Missing environment variable: $variable"
    }

    if {![file exists $::env($variable)]} {
        error "File does not exist: $::env($variable)"
    }
}

# 1. Technology LEF
puts "\nSTEP 1/6: Loading technology LEF..."
read_lef $::env(TECH_LEF)

# 2. Standard-cell LEF
puts "\nSTEP 2/6: Loading standard-cell LEF..."
read_lef $::env(CELL_LEF)

# 3. Timing library
puts "\nSTEP 3/6: Loading SS timing library..."
read_liberty $::env(LIBERTY)

# 4. Final routed database
puts "\nSTEP 4/6: Loading final routed ODB..."
read_db $::env(ODB_FILE)

# 5. Timing constraints
puts "\nSTEP 5/6: Loading final SDC..."
read_sdc $::env(SDC_FILE)

# 6. Extracted parasitics
puts "\nSTEP 6/6: Loading extracted SPEF..."
read_spef $::env(SPEF_FILE)

puts "\n=============================================="
puts " DATABASE LOADED"
puts "=============================================="

puts "\nFinal database:"
puts $::env(ODB_FILE)

puts "\nConstraints:"
puts $::env(SDC_FILE)

puts "\nParasitics:"
puts $::env(SPEF_FILE)

# Timing inspection
puts "\n=============================================="
puts " TOP 10 MAXIMUM DELAY PATHS"
puts "=============================================="

report_checks \
    -path_delay max \
    -format full_clock_expanded \
    -fields {slew cap fanout input_pin net} \
    -group_count 10

# Design setup checks
puts "\n=============================================="
puts " DESIGN SETUP CHECKS"
puts "=============================================="

check_setup -verbose

puts "\n=============================================="
puts " ASTRA-FT GUI INSPECTION READY"
puts "=============================================="


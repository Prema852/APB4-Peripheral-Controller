# Generic waveform setup for every APB4 UVM harness.
# Usage: do wave.do <top-module> <live|view>

onerror {resume}

if {$argc < 2} {
    echo "Usage: do wave.do <top-module> <live|view>"
    return
}

set TOP  [lindex $argv 0]
set MODE [lindex $argv 1]

# A live simulation normally uses dataset "sim". A WLF opened with -view uses
# the WLF filename as its dataset name.
set DATASET [dataset current]
if {$DATASET eq ""} {
    set DATASET sim
}
set ROOT "${DATASET}:/${TOP}"

view wave
configure wave -namecolwidth    240
configure wave -valuecolwidth   110
configure wave -signalnamewidth 1
configure wave -justifyvalue    left
configure wave -timelineunits   ns
radix -default hexadecimal

# Harness internals intentionally differ between adapter, interconnect, GPIO,
# Timer, and subsystem builds. Recursive discovery keeps this script valid for
# all five without depending on private instance names.
if {$MODE eq "live"} {
    log -r ${ROOT}/*
}

add wave -noupdate -r ${ROOT}/*
update

if {$MODE eq "live" && [runStatus] eq "ready"} {
    run -all
}

wave zoom full

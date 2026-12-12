#!/usr/bin/env tclsh
# Tong hop ket qua cac log mo phong.
# Chay tu goc repo:  tclsh sw/scripts/tong_hop_log.tcl [thu_muc_log]   (mac dinh: logs)
#                    hoac: make logs

# Doc mot file log, tra ve list {commit ket_qua so_phep_sai}
proc doc_log {file} {
    set commit  "?"
    set ket_qua "?"
    set sai     "-"
    set fh [open $file r]
    while {[gets $fh line] >= 0} {
        regexp {commit=([0-9a-f]+)} $line -> commit
        if {[regexp {^PASS} $line]} {
            set ket_qua PASS
            set sai 0
        } elseif {[regexp {^FAIL: ([0-9]+)/[0-9]+ phep nhan sai} $line -> n]} {
            set ket_qua FAIL
            set sai $n
        } elseif {[regexp {^FAIL: het thoi gian} $line]} {
            set ket_qua TREO
        }
    }
    close $fh
    return [list $commit $ket_qua $sai]
}

set thu_muc logs
if {$argc >= 1} {
    set thu_muc [lindex $argv 0]
}

set files [lsort [glob -nocomplain $thu_muc/*.log]]
if {[llength $files] == 0} {
    puts "Khong tim thay $thu_muc/*.log - hay chay tu goc repo"
    exit 1
}

puts [format "%-12s %-9s %-8s %s" File Commit "Ket qua" Sai]
set tong 0
set so_pass 0
foreach f $files {
    lassign [doc_log $f] commit ket_qua sai
    puts [format "%-12s %-9s %-8s %s" [file tail $f] $commit $ket_qua $sai]
    if {[string is integer -strict $sai]} {
        incr tong $sai
    }
    if {$ket_qua eq "PASS"} {
        incr so_pass
    }
}
puts "Tong so phep nhan sai: $tong"
puts "So lan PASS: $so_pass/[llength $files]"

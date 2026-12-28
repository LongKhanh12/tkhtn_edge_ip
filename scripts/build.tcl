set root [file normalize [file join [file dirname [info script]] ..]]
set core $root
set_param general.maxThreads 4
create_project edge_custom_system $root/hw -part xc7a35ticsg324-1L -force
set_property target_language Verilog [current_project]
set_property ip_repo_paths [list $root/ip_repo] [current_project]
update_ip_catalog
add_files -norecurse [list $core/board/edge_arty_top.v $root/rtl/edge_board_io.v]
update_compile_order -fileset sources_1
create_bd_design system
set clk [create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:6.0 clk_wiz_0]
set_property -dict [list CONFIG.PRIM_IN_FREQ 100 CONFIG.CLKOUT1_REQUESTED_OUT_FREQ 100 CONFIG.RESET_TYPE ACTIVE_LOW CONFIG.USE_LOCKED true CONFIG.USE_RESET true] $clk
create_bd_port -dir I -type clk -freq_hz 100000000 clk100
create_bd_port -dir I -type rst resetn
set_property CONFIG.POLARITY ACTIVE_LOW [get_bd_ports resetn]
connect_bd_net [get_bd_ports clk100] [get_bd_pins clk_wiz_0/clk_in1]
connect_bd_net [get_bd_ports resetn] [get_bd_pins clk_wiz_0/resetn]
create_bd_cell -type ip -vlnv xilinx.com:ip:microblaze:11.0 microblaze_0
apply_bd_automation -rule xilinx.com:bd_rule:microblaze -config {axi_intc {0} axi_periph {Enabled} cache {None} clk {/clk_wiz_0/clk_out1 (100 MHz)} debug_module {Debug Only} ecc {None} local_mem {64KB} preset {None}} [get_bd_cells microblaze_0]
set rst [get_bd_cells -hier -filter {VLNV =~ "xilinx.com:ip:proc_sys_reset:*"}]
if {[llength $rst] != 1} {error "Expected one reset controller"}
set resetpin [get_bd_pins $rst/ext_reset_in]
set resetnets [get_bd_nets -quiet -of_objects $resetpin]
if {[llength $resetnets]} {disconnect_bd_net [lindex $resetnets 0] $resetpin}
connect_bd_net [get_bd_ports resetn] $resetpin
create_bd_cell -type ip -vlnv codex.local:user:edge_axi_ip:1.0 edge_axi_ip_0
set buttons [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio:2.0 button_gpio]
set_property -dict [list CONFIG.C_GPIO_WIDTH 4 CONFIG.C_ALL_INPUTS 1] $buttons
set uart [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_uartlite:2.0 axi_uartlite_0]
set_property -dict [list CONFIG.C_BAUDRATE 115200 CONFIG.C_DATA_BITS 8 CONFIG.C_USE_PARITY 0] $uart
foreach pin {edge_axi_ip_0/s_axi button_gpio/S_AXI axi_uartlite_0/S_AXI} {
 apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {Master {/microblaze_0 (Periph)} Clk_master {/clk_wiz_0/clk_out1 (100 MHz)} Clk_slave {/clk_wiz_0/clk_out1 (100 MHz)} Clk_xbar {/clk_wiz_0/clk_out1 (100 MHz)}} [get_bd_intf_pins $pin]
}
create_bd_cell -type module -reference edge_board_io edge_board_io_0
connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins edge_board_io_0/clk]
connect_bd_net [get_bd_pins $rst/peripheral_aresetn] [get_bd_pins edge_board_io_0/rst_n]
foreach {name direction} {sw I btn I led O} {create_bd_port -dir $direction -from 3 -to 0 $name; connect_bd_net [get_bd_ports $name] [get_bd_pins edge_board_io_0/$name]}
foreach {a b} {edge_board_io_0/signal_out edge_axi_ip_0/signal_in edge_board_io_0/flags_in edge_axi_ip_0/flags_out edge_board_io_0/buttons button_gpio/gpio_io_i} {connect_bd_net [get_bd_pins $a] [get_bd_pins $b]}
create_bd_port -dir O uart_tx
create_bd_port -dir I uart_rx
connect_bd_net [get_bd_ports uart_tx] [get_bd_pins axi_uartlite_0/tx]
connect_bd_net [get_bd_ports uart_rx] [get_bd_pins axi_uartlite_0/rx]
assign_bd_address
foreach {cell iface addr} {edge_axi_ip_0 s_axi 0x40000000 button_gpio S_AXI 0x40020000 axi_uartlite_0 S_AXI 0x40600000} {
 set segs [get_bd_addr_segs $cell/$iface/*]
 if {[llength $segs] != 1} {error "Unexpected segments $cell: $segs"}
 assign_bd_address -offset $addr -range 64K -target_address_space [get_bd_addr_spaces microblaze_0/Data] [lindex $segs 0] -force
}
validate_bd_design
save_bd_design
generate_target all [get_files system.bd]
set wrapper [make_wrapper -files [get_files system.bd] -top]
add_files $wrapper
set_property top system_wrapper [current_fileset]
add_files -fileset constrs_1 $root/constraints/arty_a7.xdc
update_compile_order -fileset sources_1
set_property synth_checkpoint_mode None [get_files system.bd]
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
set status [get_property STATUS [get_runs impl_1]]
if {![string match "*write_bitstream Complete*" $status]} {error "Build failed: $status"}
file mkdir $root/export
open_run impl_1
report_timing_summary -file $root/export/timing.rpt
report_drc -file $root/export/drc.rpt
write_hw_platform -fixed -include_bit -force -file $root/export/edge_custom.xsa
file copy -force $root/hw/edge_custom_system.runs/impl_1/system_wrapper.bit $root/export/edge_custom.bit
puts "CUSTOM_AXI_HARDWARE_BUILD_PASS"




`ifndef GAUSSIAN_BLUR_RAL_PKG_SV
`define GAUSSIAN_BLUR_RAL_PKG_SV

package ral_pkg;

	import uvm_pkg::*;      // import the UVM library
	`include "uvm_macros.svh" // Include the UVM macros
	
	import agent_pkg::gaussian_blur_seq_item;
	import agent_pkg::gaussian_blur_adapter;
	`include "gaussian_blur_reg.sv"
    `include "gaussian_blur_reg_block.sv"
	
endpackage : ral_pkg
      
`endif

`ifndef GAUSSIAN_BLUR_REG_SV
`define GAUSSIAN_BLUR_REG_SV

class gaussian_blur_reg extends uvm_reg;

    `uvm_object_utils(gaussian_blur_reg)

    rand uvm_reg_field rg;

    function new(string name = "gaussian_blur_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    function void build(
        int unsigned width = 16,
        string access_type = "RW",
        bit is_volatile = 0,
        uvm_reg_data_t reset_value = 0,
        bit has_reset = 0
    );

        rg = uvm_reg_field::type_id::create("rg");

        rg.configure(
            this,          // Parent register
            width,         // Field width
            0,             // LSB position
            access_type,   // RW or RO
            is_volatile,   // Volatile
            reset_value,   // Reset value
            has_reset,     // Has known reset value
            1,             // Randomizable if access allows
            0              // Not individually accessible
        );

    endfunction

endclass
`endif
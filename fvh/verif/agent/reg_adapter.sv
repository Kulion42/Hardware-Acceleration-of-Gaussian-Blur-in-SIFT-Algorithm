`ifndef GAUSSIAN_BLUR_REG_ADAPTER_SV
`define GAUSSIAN_BLUR_REG_ADAPTER_SV

class gaussian_blur_adapter extends uvm_reg_adapter;

    `uvm_object_utils(gaussian_blur_adapter)

    function new(string name = "gaussian_blur_adapter");

        super.new(name);

    endfunction

    virtual function uvm_sequence_item reg2bus(
        const ref uvm_reg_bus_op rw
    );

        gaussian_blur_seq_item seq_item;

        seq_item = gaussian_blur_seq_item::type_id::create("seq_item");

        seq_item.bram_axi_ctrl = 1;

        if (rw.kind == UVM_WRITE) begin

            seq_item.axi_op = AXI_WRITE;

            seq_item.s00_axi_awaddr = rw.addr;
            seq_item.s00_axi_wdata  = rw.data;
            seq_item.s00_axi_wstrb  = 4'b1111;

        end else begin

            seq_item.axi_op = AXI_READ;

            seq_item.s00_axi_araddr = rw.addr;

        end

        return seq_item;

    endfunction

    virtual function void bus2reg(
        uvm_sequence_item bus_item,
        ref uvm_reg_bus_op rw
    );

        gaussian_blur_seq_item seq_item;

        if (!$cast(seq_item, bus_item)) begin

            `uvm_fatal("REG_ADAPTER",
                       "Incorrect seq_itemansaction type")

            return;

        end

        rw.n_bits  = 32;
        rw.byte_en = '1;

        if (seq_item.axi_op == AXI_WRITE) begin

            rw.kind = UVM_WRITE;
            rw.addr = seq_item.s00_axi_awaddr;
            rw.data = seq_item.s00_axi_wdata;

            rw.status = (seq_item.s00_axi_bresp === 2'b00)
                      ? UVM_IS_OK
                      : UVM_NOT_OK;

        end else begin

            rw.kind = UVM_READ;
            rw.addr = seq_item.s00_axi_araddr;
            rw.data = seq_item.s00_axi_rdata;

            rw.status = (seq_item.s00_axi_rresp === 2'b00)
                      ? UVM_IS_OK
                      : UVM_NOT_OK;

        end

    endfunction

endclass
`endif
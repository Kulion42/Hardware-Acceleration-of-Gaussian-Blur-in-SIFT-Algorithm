
`ifndef DRIVER_SV
`define DRIVER_SV

class gaussian_blur_driver extends uvm_driver#(gaussian_blur_seq_item);

    `uvm_component_utils(gaussian_blur_driver)
    
    virtual interface gaussian_blur_if vif;
    
    function new(string name = "driver", uvm_component parent = null);
        super.new(name, parent);
        if (!uvm_config_db#(virtual gaussian_blur_if)::get(this, "", "gaussian_blur_if", vif))
            `uvm_fatal("NOVIF", {"Virtual interface must be set for: ", get_full_name(), ".vif"})        
    endfunction
    
    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        
    endfunction : connect_phase
        
    task main_phase(uvm_phase phase);

    vif.s00_axi_awaddr  = '0;
    vif.s00_axi_awprot  = '0;
    vif.s00_axi_awvalid = 0;

    vif.s00_axi_wdata   = '0;
    vif.s00_axi_wstrb   = '0;
    vif.s00_axi_wvalid  = 0;

    vif.s00_axi_bready  = 0;

    vif.s00_axi_araddr  = '0;
    vif.s00_axi_arprot  = '0;
    vif.s00_axi_arvalid = 0;

    vif.s00_axi_rready  = 0;

    forever begin
		@(posedge vif.clk);	 
		if (vif.rst)
		begin
		seq_item_port.get_next_item(req);  //uzme jedan seq item 
		`uvm_info(get_type_name(), $sformatf("Driver sending...\n%s", req.sprint()), UVM_HIGH)

        //seq_item_port.item_done();
        //$display("bram_axi_ctrl = %d", req.bram_axi_ctrl);
        
        if (req.bram_axi_ctrl == 0) begin
            //BRAM     
            @(negedge vif.clk);      
            vif.main_bram_a_en_i    = req.main_bram_a_en_i;
            vif.main_bram_a_we_i    = req.main_bram_a_we_i;
            vif.main_bram_a_addr_i  = req.main_bram_a_addr_i;
            vif.main_bram_a_wdata_i = req.main_bram_a_wdata_i;
            @(posedge vif.clk);
            @(negedge vif.clk);
            vif.main_bram_a_en_i = 0;
            vif.main_bram_a_we_i = 0;
            //$display("Data sent to bram");
        end
        else begin
            case (req.axi_op)
                AXI_WRITE: begin
                    //AXI write
                    @(negedge vif.clk);
                    vif.s00_axi_awaddr  = req.s00_axi_awaddr;
                    vif.s00_axi_awprot  = 0;
                    vif.s00_axi_awvalid = 1;
                    vif.s00_axi_wdata   = req.s00_axi_wdata;
                    vif.s00_axi_wstrb   = req.s00_axi_wstrb;
                    vif.s00_axi_wvalid  = 1;
                    vif.s00_axi_bready  = 1;
                                    // Address and data channels are independent.
                    fork
                        begin
                            do begin
                                @(posedge vif.clk);
                            end while (!vif.s00_axi_awready);

                            @(negedge vif.clk);
                            vif.s00_axi_awvalid = 0;
                        end

                        begin
                            do begin
                                @(posedge vif.clk);
                            end while (!vif.s00_axi_wready);

                            @(negedge vif.clk);
                            vif.s00_axi_wvalid = 0;
                        end

                        begin
                            do begin
                                @(posedge vif.clk);
                            end while (!vif.s00_axi_bvalid);

                            req.s00_axi_bresp = vif.s00_axi_bresp;

                            @(negedge vif.clk);
                            vif.s00_axi_bready = 0;
                        end
                    join
                end
                AXI_READ: begin
                    //AXI read
                    @(negedge vif.clk);
                    vif.s00_axi_araddr  = req.s00_axi_araddr;
                    vif.s00_axi_arprot  = 0;
                    vif.s00_axi_arvalid = 1;
                    vif.s00_axi_rready  = 1;
                    fork
                        begin
                            do begin
                                @(posedge vif.clk);
                            end while (!vif.s00_axi_arready);

                            @(negedge vif.clk);
                            vif.s00_axi_arvalid = 0;
                        end

                        begin
                            do begin
                                @(posedge vif.clk);
                            end while (!vif.s00_axi_rvalid);

                            req.s00_axi_rdata = vif.s00_axi_rdata;
                            req.s00_axi_rresp = vif.s00_axi_rresp;

                            @(negedge vif.clk);
                            vif.s00_axi_rready = 0;
                        end
                    join
                end
                default: begin
                    `uvm_fatal("AXI_OP_NOT_IMPLEMENTED", $sformatf("AXI operation %0d is not implemented in driver", req.axi_op));
                end
            endcase
		end
        
        seq_item_port.item_done();
    end
    end
   endtask : main_phase
endclass : gaussian_blur_driver

`endif

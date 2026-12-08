
`ifndef MONITOR_SV
`define MONITOR_SV

class gaussian_blur_monitor extends uvm_monitor;

    bit checks_enable = 1;
    bit coverage_enable = 1;
    int fd;
    int tmp, tmp1, tmp2;
    gaussian_blur_config cfg;
    
    uvm_analysis_port #(gaussian_blur_seq_item) item_collected_port;
    
    `uvm_component_utils_begin(gaussian_blur_monitor)
        `uvm_field_int(checks_enable, UVM_DEFAULT)
        `uvm_field_int(coverage_enable, UVM_DEFAULT)       
    `uvm_component_utils_end
    
    virtual interface gaussian_blur_if vif;
    
    gaussian_blur_seq_item curr_it;
    
    
    function new(string name = "gaussian_blur_monitor", uvm_component parent = null);
        super.new(name, parent);
        
        item_collected_port = new("item_collected_port", this);
        //bram_cover = new();
        
    endfunction    

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
       if (!uvm_config_db#(virtual gaussian_blur_if)::get(this, "", "gaussian_blur_if", vif))
            `uvm_fatal("NOVIF",{"virtual interface must be set:",get_full_name(),".vif"})
        
        //Geting from configuration database
         if(!uvm_config_db#(gaussian_blur_config)::get(this, "", "gaussian_blur_config", cfg))
            `uvm_fatal("NOCONFIG",{"Config object must be set for: ",get_full_name(),".cfg"})
        //----------------------------------------------------------------------------------
    endfunction : build_phase
    
    function void connect_phase(uvm_phase phase);
      super.connect_phase(phase);
      
    endfunction : connect_phase
   
    task main_phase(uvm_phase phase);

        bit pending_read = 0;

        logic [$bits(vif.main_bram_a_addr_i)-1:0] pending_addr;
        
        fd = $fopen(cfg.tag, "w+");
        if (fd) 
            `uvm_info(get_name(), $sformatf("Successfully opened main_bram_read_file"),UVM_HIGH)
        else
            `uvm_info(get_name(), $sformatf("Error opening main_bram_read_file"),UVM_HIGH)
                        
        forever begin
        @(posedge vif.clk);
        if(vif.rst)
        begin
            curr_it = gaussian_blur_seq_item::type_id::create("curr_it",this);
            if (curr_it == null) begin
                `uvm_fatal("CURR_IT_NULL", "Curr_it is null!")
            end
                     // Collect response from the previous
            // clock cycle's BRAM read request.

            if (pending_read) begin

                curr_it = gaussian_blur_seq_item::type_id::create( "curr_it", this);

                curr_it.main_bram_a_addr_i = pending_addr;

                curr_it.main_bram_a_rdata_o = vif.main_bram_a_rdata_o;
                $fdisplay(
                        fd,
                        "%0d\t%0d",
                        curr_it.main_bram_a_rdata_o[31:16],
                        curr_it.main_bram_a_rdata_o[15:0]
                 );
                item_collected_port.write(curr_it);

            end

            // Capture the current read request.
            pending_read = vif.main_bram_a_en_i && (vif.main_bram_a_we_i == '0);

            if (pending_read) begin
                pending_addr = vif.main_bram_a_addr_i;

            end
        end
        end
      //  $fclose(fd);    
   endtask : main_phase

   function void final_phase(uvm_phase phase);
        super.final_phase(phase);

    if (fd) begin

        $fclose(fd);
        fd = 0;
    end
    endfunction

endclass : gaussian_blur_monitor

`endif

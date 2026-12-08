
`ifndef GAUSSIAN_BLUR_BASE_SEQ_SV
`define GAUSSIAN_BLUR_BASE_SEQ_SV

   parameter AXI_BASE = 5'b00000;  
   parameter IMG_WIDTH_REG_OFFSET = 5'b00000; 
   parameter IMG_HEIGHT_REG_OFFSET = 5'b00100;
   parameter IMG_OFFSET_UP_REG_OFFSET = 5'b01000; 
   parameter IMG_OFFSET_DOWN_REG_OFFSET = 5'b01100;
   parameter NUM_IMG_OCT_REG_OFFSET = 5'b10000;
   parameter START_REG_OFFSET = 5'b11000;
   parameter RESET_REG_OFFSET = 5'b10100;
   parameter READY_REG_OFFSET = 5'b11100;

class gaussian_blur_base_seq extends uvm_sequence#(gaussian_blur_seq_item);

   `uvm_object_utils(gaussian_blur_base_seq)
   `uvm_declare_p_sequencer(gaussian_blur_sequencer)

   gaussian_blur_seq_item req_item;
   gaussian_blur_reg_block ral;

   function new(string name = "gaussian_blur_base_seq");
      super.new(name);
   endfunction


   // objections are raised in pre_body
   virtual task pre_body();
      uvm_phase phase = get_starting_phase();
      if (phase != null)
        phase.raise_objection(this, {"Running sequence '", get_full_name(), "'"});
   endtask : pre_body

   // objections are dropped in post_body
   virtual task post_body();
      uvm_phase phase = get_starting_phase();
      if (phase != null)
        phase.drop_objection(this, {"Completed sequence '", get_full_name(), "'"});
   endtask : post_body

   virtual task pre_start();
        super.pre_start();
        if (ral == null)
            `uvm_fatal("NO_RAL", "Register model not assigned")
   endtask

   task write_reg(
      uvm_reg rg,
      uvm_reg_data_t data
   );

      uvm_status_e status;

      rg.write(
         status,
         data,
         .path(UVM_FRONTDOOR),
         .parent(this)
      );

      if (status != UVM_IS_OK)
         `uvm_fatal("REG_WRITE",
                     {"Write failed: ", rg.get_name()})

    endtask

    task read_reg(
      uvm_reg rg,
      output uvm_reg_data_t data
   );

      uvm_status_e status;

      rg.read(
         status,
         data,
         .path(UVM_FRONTDOOR),
         .parent(this)
      );

      if (status != UVM_IS_OK)
         `uvm_fatal("REG_READ",
                    {"Read failed: ", rg.get_name()})

   endtask

   task wait_ready(
      bit expected,
      int unsigned max_reads = 1000000
   );

      uvm_reg_data_t data;

      repeat (max_reads) begin

         read_reg(ral.ready_reg, data);

         if (data[0] === expected)
               return;

      end

      `uvm_fatal("READY_TIMEOUT",
         $sformatf(
               "READY did not become %0b after %0d reads",
               expected,
               max_reads
         )
      )

   endtask

endclass : gaussian_blur_base_seq

class configure_seq extends gaussian_blur_base_seq;

   `uvm_object_utils(configure_seq)

   function new(string name = "configure_seq");
     super.new(name);
   endfunction

   virtual task body();

      write_reg(ral.img_width, p_sequencer.cfg.img_width);
      write_reg(ral.img_height, p_sequencer.cfg.img_height);

      write_reg(ral.offset_up, p_sequencer.cfg.img_offset_up);
      write_reg(ral.offset_down, p_sequencer.cfg.img_offset_down);

      write_reg(ral.img_per_octave, p_sequencer.cfg.num_img_per_oct);

   endtask

endclass

class reset_seq extends gaussian_blur_base_seq;

   `uvm_object_utils(reset_seq)

   function new(string name = "reset_seq");
      super.new(name);
   endfunction

   virtual task body();

      write_reg(ral.start_reg, 0);

      write_reg(ral.reset_reg, 1);

      wait_ready(1);

      write_reg(ral.reset_reg, 0);

      `uvm_info("RESET_SEQ",
               "Accelerator reset completed",
               UVM_MEDIUM)

   endtask

endclass

class start_seq extends gaussian_blur_base_seq;

   `uvm_object_utils(start_seq)

   function new(string name = "start_seq");
     super.new(name);
   endfunction

   virtual task body();

      wait_ready(1);

      write_reg(ral.start_reg, 1);

      wait_ready(0);

      write_reg(ral.start_reg, 0);

      wait_ready(1);

      `uvm_info("START_SEQ",
               "Gaussian blur completed",
               UVM_MEDIUM)

   endtask

endclass

class gaussian_blur_seq extends gaussian_blur_base_seq;

   `uvm_object_utils(gaussian_blur_seq)

   rand bit [15:0] width;
   rand bit [15:0] height;
   rand bit [15:0] offset_up;
   rand bit [15:0] offset_down;
   rand bit [15:0] img_per_octave;

   function new(string name = "gaussian_blur_seq");
      super.new(name);
   endfunction

   virtual task body();

      configure_seq cfg_seq;
      reset_seq     rst_seq;
      start_seq     run_seq;

      cfg_seq = configure_seq::type_id::create("cfg_seq");
      rst_seq = reset_seq::type_id::create("rst_seq");
      run_seq = start_seq::type_id::create("run_seq");

      cfg_seq.ral = ral;
      rst_seq.ral = ral;
      run_seq.ral = ral;

      // Initialize the accelerator.
      rst_seq.start(p_sequencer, this);

      // Configure the accelerator.
      cfg_seq.start(p_sequencer, this);

      $display("\nLoading image part begins...\n");
      load_image_part();

      // Execute Gaussian blur.
      run_seq.start(p_sequencer, this);

      $display("\nReading results from bram\n");
      read_back();

   endtask

   virtual task load_image_part();
      for (int i = 0 ; i < p_sequencer.cfg.img_width*p_sequencer.cfg.img_height/2 ; i++)
         begin
            `uvm_do_with(req_item,{   
               req_item.bram_axi_ctrl == 0;    
               req_item.main_bram_a_en_i == 1'b1;    
               req_item.main_bram_a_we_i == 4'b1111;    
               req_item.main_bram_a_addr_i == i*4; 
               req_item.main_bram_a_wdata_i == p_sequencer.cfg.main_bram_wdata_arr[i];
            });                    
         end
         `uvm_do_with(req_item,{   
            req_item.bram_axi_ctrl == 0;    
            req_item.main_bram_a_en_i == 1'b0;    
            req_item.main_bram_a_we_i == 4'b0000;    
            req_item.main_bram_a_addr_i == 17'd0; 
            req_item.main_bram_a_wdata_i == 32'd0;
         });  
      //`uvm_fatal("LOAD_IMAGE_PART_NOT_IMPLEMENTED", "load_image_part() must be implemented in derived classes");
   endtask : load_image_part

   virtual task read_back();
      for (int i = 0 ; i < p_sequencer.cfg.img_width*(p_sequencer.cfg.img_height - p_sequencer.cfg.img_offset_up - p_sequencer.cfg.img_offset_down)/2  ; i++)
         begin
            `uvm_do_with(req_item,{   
               req_item.bram_axi_ctrl == 0;    
               req_item.main_bram_a_en_i == 1'b1;    
               req_item.main_bram_a_we_i == 4'b0000;    
               req_item.main_bram_a_addr_i == i*4; 
            });                    
         end
         `uvm_do_with(req_item,{   
            req_item.bram_axi_ctrl == 0;    
            req_item.main_bram_a_en_i == 1'b0;    
            req_item.main_bram_a_we_i == 4'b0000;    
            req_item.main_bram_a_addr_i == 17'd0; 
            req_item.main_bram_a_wdata_i == 32'd0;
         });  
      //`uvm_fatal("READ_BACK_NOT_IMPLEMENTED", "read_back() must be implemented in derived classes");
   endtask : read_back

endclass : gaussian_blur_seq

`endif


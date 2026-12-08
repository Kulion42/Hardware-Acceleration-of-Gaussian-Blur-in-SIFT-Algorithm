class gaussian_blur_reg_block extends uvm_reg_block;

    `uvm_object_utils(gaussian_blur_reg_block)

    rand gaussian_blur_reg img_width;
    rand gaussian_blur_reg img_height;

    rand gaussian_blur_reg offset_up;
    rand gaussian_blur_reg offset_down;

    rand gaussian_blur_reg img_per_octave;

    gaussian_blur_reg reset_reg;
    gaussian_blur_reg start_reg;
    gaussian_blur_reg ready_reg;

    function new(string name = "gaussian_blur_reg_block");

        super.new(name, UVM_NO_COVERAGE);

    endfunction

    virtual function void build();

        default_map = create_map(
            "axi_map",
            'h0,
            4,
            UVM_LITTLE_ENDIAN,
            1
        );

        img_width      = create_reg("img_width",      16);
        img_height     = create_reg("img_height",     16);
        offset_up      = create_reg("offset_up",      16);
        offset_down    = create_reg("offset_down",    16);
        img_per_octave = create_reg("img_per_octave", 16);

        reset_reg = create_reg("reset_reg", 1);
        start_reg = create_reg("start_reg", 1);
        ready_reg = create_reg("ready_reg", 1, "RO", 1);

        default_map.add_reg(img_width,      'h00, "RW");
        default_map.add_reg(img_height,     'h04, "RW");
        default_map.add_reg(offset_up,      'h08, "RW");
        default_map.add_reg(offset_down,    'h0C, "RW");
        default_map.add_reg(img_per_octave, 'h10, "RW");

        default_map.add_reg(reset_reg, 'h14, "RW");
        default_map.add_reg(start_reg, 'h18, "RW");
        default_map.add_reg(ready_reg, 'h1C, "RO");

        ready_reg.rg.set_compare(UVM_NO_CHECK);

    endfunction

    function gaussian_blur_reg create_reg(
        string name,
        int width,
        string access_type = "RW",
        bit is_volatile = 0
    );

        gaussian_blur_reg rg;

        rg = gaussian_blur_reg::type_id::create(name);

        rg.configure(this, null, "");
        rg.build(width, access_type, is_volatile);

        return rg;

    endfunction

endclass
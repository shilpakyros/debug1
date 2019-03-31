module jtag_tdo_mux (
    input  wire tck,
    input  wire trst_n,

    input  wire shift_ir,
    input  wire shift_dr,

    input  wire ir_tdo,
    input  wire dmi_tdo,
    input  wire idcode_tdo,
    input  wire bypass_tdo,

    input  wire dmi_enable,
    input  wire idcode_enable,
    input  wire bypass_enable,

    output wire tdo
);

reg tdo_r;

always @(negedge tck or negedge trst_n) begin
    if (!trst_n)
        tdo_r <= 1'b0;
    else begin
        if (shift_ir)
            tdo_r <= ir_tdo;

        else if (shift_dr) begin
            if (dmi_enable)
                tdo_r <= dmi_tdo;
            else if (idcode_enable)
                tdo_r <= idcode_tdo;
            else
                tdo_r <= bypass_tdo;   
        end

        else
            tdo_r <= 1'b0;
    end
end

assign tdo = tdo_r;

endmodule         

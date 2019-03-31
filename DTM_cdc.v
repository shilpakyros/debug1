module DTM_cdc (
    // -------------------------
    // tck domain
    // -------------------------
    input          tck,
    input          trst_n,

    input wire          issue_req,          
    input wire  [6:0]  dtm_dmi_addr,
    input wire  [31:0] dmi_data,
    input wire  [1:0]  dtm_dmi_op,

    output reg         tck_resp_pulse,    
    output reg  [31:0] tck_resp_data,
    output reg  [1:0]  tck_resp_op,

    // -------------------------
    // system clock domain
    // -------------------------
    input       PCLK,
    input       PRESETn,

    output reg         sys_req_pulse,      
    output reg  [6:0]  sys_req_addr,
    output reg  [31:0] sys_req_data,
    output reg  [1:0]  sys_req_op,

    input  wire        sys_resp_valid,
    input  wire [31:0] sys_resp_data,
    input  wire [1:0]  sys_resp_op
);



    //input registration
    reg        issue_req_r;
	reg [6:0]  dtm_dmi_addr_r;
	reg [31:0] dmi_data_r;
	reg [1:0]  dtm_dmi_op_r;

	always @(posedge tck or negedge trst_n) begin
	    if (!trst_n) begin
	        issue_req_r <= 1'b0;
	        dtm_dmi_addr_r  <= 7'd0;
	        dmi_data_r <= 32'd0;
	        dtm_dmi_op_r    <= 2'd0;
	    end
	    else begin
	        issue_req_r <= issue_req;
	        dtm_dmi_addr_r  <= dtm_dmi_addr;
	        dmi_data_r <= dmi_data;
	        dtm_dmi_op_r    <= dtm_dmi_op;
	    end
	end


	// ---------- DBG domain ----------
	reg        sys_resp_valid_r;
	reg [31:0] sys_resp_data_r;
	reg [1:0]      sys_resp_op_r;

	always @(posedge PCLK or negedge PRESETn) begin
	    if (!PRESETn) begin
	        sys_resp_valid_r <= 1'b0;
	        sys_resp_data_r <= 32'd0;
	        sys_resp_op_r <= 2'b0;
	    end
	    else begin
	        sys_resp_valid_r <= sys_resp_valid;
	        sys_resp_data_r  <= sys_resp_data;
	        sys_resp_op_r    <= sys_resp_op;
	    end
	end



    // =========================================================
    // tck -> PCLK 
    // =========================================================

    reg tck_req_toggle;
    reg sys_req_toggle_ff1, sys_req_toggle_ff2;

    // toggle on new request (tck domain)
    always @(posedge tck or negedge trst_n) begin
        if (!trst_n)
            tck_req_toggle <= 1'b0;
        else if (issue_req_r)
            tck_req_toggle <= ~tck_req_toggle;
    end

    // synchronize toggle into PCLK
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            sys_req_toggle_ff1 <= 1'b0;
            sys_req_toggle_ff2 <= 1'b0;
        end else begin
            sys_req_toggle_ff1 <= tck_req_toggle;
            sys_req_toggle_ff2 <= sys_req_toggle_ff1;
        end
    end

    // detect pulse in PCLK
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            sys_req_pulse <= 1'b0;
            sys_req_addr  <= 7'b0;
            sys_req_data  <= 32'b0;
            sys_req_op    <= 2'b0;
        end else begin
            sys_req_pulse <= sys_req_toggle_ff1 ^ sys_req_toggle_ff2;

            if (sys_req_toggle_ff1 ^ sys_req_toggle_ff2) begin
                sys_req_addr <= dtm_dmi_addr_r;
                sys_req_data <= dmi_data_r;
                sys_req_op   <= dtm_dmi_op_r;
            end
        end
    end

    // =========================================================
    // PCLK -> tck 
    // =========================================================

    reg sys_resp_toggle;
    reg tck_resp_toggle_ff1, tck_resp_toggle_ff2;

    // toggle on response valid (sys domain)
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn)
            sys_resp_toggle <= 1'b0;
        else if (sys_resp_valid_r)
            sys_resp_toggle <= ~sys_resp_toggle;
    end

    // synchronize toggle into tck
    always @(posedge tck or negedge trst_n) begin
        if (!trst_n) begin
            tck_resp_toggle_ff1 <= 1'b0;
            tck_resp_toggle_ff2 <= 1'b0;
        end else begin
            tck_resp_toggle_ff1 <= sys_resp_toggle;
            tck_resp_toggle_ff2 <= tck_resp_toggle_ff1;
        end
    end

    // detect pulse in tck domain
    always @(posedge tck or negedge trst_n) begin
        if (!trst_n) begin
            tck_resp_pulse <= 1'b0;
            tck_resp_data  <= 32'b0;
            tck_resp_op    <= 2'b0;
        end else begin
            tck_resp_pulse <= tck_resp_toggle_ff1 ^ tck_resp_toggle_ff2;

            if (tck_resp_toggle_ff1 ^ tck_resp_toggle_ff2) begin
                tck_resp_data <= sys_resp_data_r;
                tck_resp_op   <= sys_resp_op_r;
            end
        end
    end

endmodule



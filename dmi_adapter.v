
module dmi_adapter (

    // ================================
    // PCLK DOMAIN
    // ================================
    input  wire        PCLK,
    input  wire        PRESETn,

    input  wire        dmi_req_valid,
    input  wire [6:0]  dmi_req_addr,
    input  wire [31:0] dmi_req_wdata,
    input  wire [1:0]  dmi_req_op,

    output reg         resp_valid,
    output reg [31:0]  resp_rdata,
    output reg         resp_error,

    // ================================
    // DBG_CLK DOMAIN
    // ================================
    input  wire        dbg_clk,
    input  wire        dbg_resetn,

    output reg         dmi_valid,
    output reg [6:0]   dmi_addr,
    output reg [31:0]  dmi_wdata,
    output reg [1:0]   dmi_op,

    input  wire        resp_valid_dbg,
    input  wire [31:0] resp_rdata_dbg,
    input  wire        resp_error_dbg
);


	// ==================================================
	// INPUT REGISTRATION (for MOD_NO_IPRG)
	// ==================================================

	// ---------- PCLK domain ----------
	reg        dmi_req_valid_r;
	reg [6:0]  dmi_req_addr_r;
	reg [31:0] dmi_req_wdata_r;
	reg [1:0]  dmi_req_op_r;

	always @(posedge PCLK or negedge PRESETn) begin
	    if (!PRESETn) begin
	        dmi_req_valid_r <= 1'b0;
	        dmi_req_addr_r  <= 7'd0;
	        dmi_req_wdata_r <= 32'd0;
	        dmi_req_op_r    <= 2'd0;
	    end
	    else begin
	        dmi_req_valid_r <= dmi_req_valid;
	        dmi_req_addr_r  <= dmi_req_addr;
	        dmi_req_wdata_r <= dmi_req_wdata;
	        dmi_req_op_r    <= dmi_req_op;
	    end
	end


	// ---------- DBG domain ----------
	reg        resp_valid_dbg_r;
	reg [31:0] resp_rdata_dbg_r;
	reg        resp_error_dbg_r;

	always @(posedge dbg_clk or negedge dbg_resetn) begin
	    if (!dbg_resetn) begin
	        resp_valid_dbg_r <= 1'b0;
	        resp_rdata_dbg_r <= 32'd0;
	        resp_error_dbg_r <= 1'b0;
	    end
	    else begin
	        resp_valid_dbg_r <= resp_valid_dbg;
	        resp_rdata_dbg_r <= resp_rdata_dbg;
	        resp_error_dbg_r <= resp_error_dbg;
	    end
	end

    // ============================================================
    // ===================== REQUEST PATH ==========================
    // ============================================================

    reg req_toggle_pclk;
    reg req_toggle_ff1, req_toggle_ff2;

    // Generate toggle in PCLK domain
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn)begin
            req_toggle_pclk <= 1'b0;
//            resp_valid <= 1'b0;
//            resp_rdata <= 32'h0;
//            resp_error   <= 1'b0;
//            req_toggle_ff1   <= 1'b0;
//            req_toggle_ff2   <= 1'b0;
		end 
			else if (dmi_req_valid_r)
            req_toggle_pclk <= ~req_toggle_pclk;
    end

    // Sync to DBG domain
    always @(posedge dbg_clk or negedge dbg_resetn) begin
        if (!dbg_resetn) begin
            req_toggle_ff1 <= 1'b0;
            req_toggle_ff2 <= 1'b0;
        end else begin
            req_toggle_ff1 <= req_toggle_pclk;
            req_toggle_ff2 <= req_toggle_ff1;
        end
    end

    wire req_pulse = req_toggle_ff1 ^ req_toggle_ff2;

    // Latch request in DBG domain
    always @(posedge dbg_clk or negedge dbg_resetn) begin
        if (!dbg_resetn) begin
            dmi_valid <= 1'b0;
            dmi_addr  <= 7'b0;
            dmi_wdata <= 32'b0;
            dmi_op    <= 2'b0;
        end else begin
            dmi_valid <= req_pulse;

            if (req_pulse) begin
                dmi_addr  <= dmi_req_addr_r;
                dmi_wdata <= dmi_req_wdata_r;
                dmi_op    <= dmi_req_op_r;
            end
        end
    end

    // ============================================================
    // ===================== RESPONSE PATH =========================
    // ============================================================

    reg resp_toggle_dbg;
    reg resp_toggle_ff1, resp_toggle_ff2;

    reg [31:0] resp_rdata_hold;
    reg        resp_error_hold;

    // Latch response in DBG domain FIRST, then toggle
    always @(posedge dbg_clk or negedge dbg_resetn) begin
        if (!dbg_resetn) begin
            resp_toggle_dbg  <= 1'b0;
            resp_rdata_hold  <= 32'b0;
            resp_error_hold  <= 1'b0;
        end
        else if (resp_valid_dbg_r) begin
            // 1?? Hold data
            resp_rdata_hold <= resp_rdata_dbg_r;
            resp_error_hold <= resp_error_dbg_r;

            // 2?? Then toggle
            resp_toggle_dbg <= ~resp_toggle_dbg;
        end
    end

    // Sync toggle to PCLK domain
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            resp_toggle_ff1 <= 1'b0;
            resp_toggle_ff2 <= 1'b0;
        end
        else begin
            resp_toggle_ff1 <= resp_toggle_dbg;
            resp_toggle_ff2 <= resp_toggle_ff1;
        end
    end

    wire resp_pulse = resp_toggle_ff1 ^ resp_toggle_ff2;

    // Final response latch in PCLK domain
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            resp_valid <= 1'b0;
            resp_rdata <= 32'b0;
            resp_error <= 1'b0;
        end
        else begin
            resp_valid <= resp_pulse;

            if (resp_pulse) begin
                resp_rdata <= resp_rdata_hold;
                resp_error <= resp_error_hold;
            end
        end
    end

endmodule




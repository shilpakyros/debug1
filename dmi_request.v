

module dmi_request (
    input  wire        PCLK,
    input  wire        PRESETn,

    input  wire        apb_req_valid,
    input  wire        apb_write,
    input  wire [6:0]  apb_addr,
    input  wire [31:0] apb_wdata,

    input  wire        dm_busy,
    input  wire        resp_valid,
    input  wire [31:0] resp_rdata,
    input  wire        resp_error,

    output reg         dmi_req_valid,
    output reg  [1:0]  dmi_req_op,
    output reg  [6:0]  dmi_req_addr,
    output reg  [31:0] dmi_req_wdata,

    output reg         apb_done,
    output reg  [31:0] apb_rdata,
    output reg         apb_error
);

    parameter   STATE_IDLE=2'b00,
                STATE_WAIT=2'b01;
    reg [1:0] state;

	reg	       apb_req_valid_r;
	reg		   apb_write_r;
	reg  [6:0] apb_addr_r;
	reg	[31:0] apb_wdata_r;
	reg 	   dm_busy_r;
	reg 	   resp_valid_r;
	reg	[31:0] resp_rdata_r;
	reg 	   resp_error_r;

	always @(posedge PCLK or negedge PRESETn) begin
		if (!PRESETn) begin
			apb_req_valid_r <= 1'b0;
			apb_write_r		<= 1'b0;
			apb_addr_r		<= 7'd0;
			apb_wdata_r		<= 32'h0;
			dm_busy_r		<= 1'b0;
			resp_valid_r	<= 1'b0;
			resp_rdata_r	<= 32'h0;
			resp_error_r 	<= 1'b0;
		end
		else begin
			apb_req_valid_r <= apb_req_valid;
			apb_write_r		<= apb_write;
			apb_addr_r		<= apb_addr;
			apb_wdata_r		<= apb_wdata;
			dm_busy_r		<= dm_busy;
			resp_valid_r	<= resp_valid;
			resp_rdata_r	<= resp_rdata;
			resp_error_r 	<= resp_error;	
		end
	end

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            state <= STATE_IDLE;
            dmi_req_valid <= 1'b0;
            apb_done      <= 1'b0;
            apb_rdata     <= 32'h0;
            apb_error     <= 1'b0;
            dmi_req_wdata <= 32'h0;
            dmi_req_op    <= 2'd0;
            dmi_req_addr  <= 7'd0;

        end else begin
            dmi_req_valid <= 1'b0;
            apb_done <= 1'b0;

            case (state)
                STATE_IDLE: begin
                    if (apb_req_valid_r && !dm_busy_r) begin
                        dmi_req_valid <= 1'b1;
                        dmi_req_op <= apb_write_r ? 2'b10 : 2'b01;
                        dmi_req_addr <= apb_addr_r;
                        dmi_req_wdata <= apb_wdata_r;
                        state <= STATE_WAIT;
                    end
                end

                STATE_WAIT: begin
                    if (resp_valid_r) begin
                        apb_rdata <= resp_rdata_r;
                        apb_error <= resp_error_r;
                        apb_done <= 1'b1;
                        state <= STATE_IDLE;
                    end
                end
				
				default: begin
					state 		  <= 2'd0;
        	     	dmi_req_valid <= 1'b0;
            		apb_done      <= 1'b0;
            		apb_rdata     <= 32'h0;
            		apb_error     <= 1'b0;
            		dmi_req_wdata <= 32'h0;
            		dmi_req_op    <= 2'b0;
            		dmi_req_addr  <= 7'b0;
	
    			end

            endcase
        end
    end
endmodule












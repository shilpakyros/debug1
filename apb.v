
module DMI_Slave (
    input  wire        PCLK,
    input  wire        PRESETn,

    // APB interface
    input  wire        PSELx,
    input  wire        PENABLE,
    input  wire        PWRITE,
    input  wire [6:0]  PADDR,
    input  wire [31:0] PWDATA,

    output reg  [31:0] PRDATA,
    output reg         PREADY,
    output reg         PSLVERR,

    // To DMI request block
    output reg         apb_req_valid,
    output             apb_write,
    output reg  [6:0]  apb_addr,
    output reg  [31:0] apb_wdata,

    // From DMI request block
    input  wire        apb_done,
    input  wire [31:0] apb_rdata,
    input  wire        apb_error
);

    reg        PSELx_r, PENABLE_r, PWRITE_r;
    reg [6:0]  PADDR_r;
    reg [31:0] PWDATA_r;
    reg        apb_done_r;
    reg [31:0] apb_rdata_r;
    reg        apb_error_r;

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            PSELx_r     <= 1'b0;
            PENABLE_r   <= 1'b0;
            PWRITE_r    <= 1'b0;
            PADDR_r     <= 7'd0;
            PWDATA_r    <= 32'd0;
            apb_done_r  <= 1'b0;
            apb_rdata_r <= 32'h0;
            apb_error_r <= 1'b0;
        end else begin
            PSELx_r     <= PSELx;
            PENABLE_r   <= PENABLE;
            PWRITE_r    <= PWRITE;
            PADDR_r     <= PADDR;
            PWDATA_r    <= PWDATA;
            apb_done_r  <= apb_done;
            apb_rdata_r <= apb_rdata;
            apb_error_r <= apb_error;
        end
    end



    //---------------- MEMORY ----------------
   // reg [31:0] mem [0:127];   
    //integer i;

    //---------------- FSM ----------------
    parameter IDLE   = 2'b00;
    parameter SETUP  = 2'b01;
    parameter ACCESS1 = 2'b10;

    reg [1:0] state, next_state;

    reg apb_write_r;
    assign apb_write = apb_write_r;

  // always @(posedge clk) begin
  //  if (req_write)
    //    apb_write_r <= 1'b1;
  // end

    //---------------- STATE REG ------------
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn)
            state <= IDLE;
        else
            state <= next_state;
    end

    //---------------- NEXT STATE ------------
    always @(PSELx_r,PENABLE_r,state,apb_done_r) begin
        next_state = state;
        case (state)
            IDLE  : if (PSELx_r && !PENABLE_r) next_state = SETUP;
            SETUP : next_state = ACCESS1;
            ACCESS1: if (apb_done_r) next_state = IDLE;

        default:
        next_state = IDLE;
        endcase
    end

       
//always @(state,PWRITE_r,PADDR_r,PWDATA_r,apb_done_r,apb_error_r,apb_rdata_r) begin
always@(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn) begin
        PREADY        <= 1'b0;
        PRDATA        <= 32'h0;
        PSLVERR       <= 1'b0;
        apb_req_valid <= 1'b0;
        apb_wdata     <=32'h0;
        apb_write_r   <=1'b0;
        apb_addr      <=7'b0;

      //  for(i=0; i<128; i=i+1)
          //  mem[i]<=32'h0;
       
    end else begin
        PREADY        <= 1'b0;
        PSLVERR       <= 1'b0;
        apb_req_valid <= 1'b0;
        PRDATA        <= 32'h0;  

        case (state)

            SETUP: begin
                apb_req_valid <= 1'b1;
                apb_write_r   <= PWRITE_r;
                apb_addr      <= PADDR_r;
                apb_wdata     <= PWDATA_r;
            end

ACCESS1: begin
  if (apb_done_r) begin
    PREADY  <= 1'b1;
    PSLVERR <= apb_error_r;

    if(!apb_write_r)
      PRDATA <= apb_rdata_r;
    else
      PRDATA <= 32'h0;
  end
end
   default : begin
        PREADY        <= 1'b0;
        PRDATA        <= 32'h0;
        PSLVERR       <= 1'b0;
        apb_req_valid <= 1'b0;
        apb_wdata     <= 32'h0;
        apb_write_r   <= 1'b0;
        apb_addr      <= 7'b0;
        
    end


        endcase
    end
end

 
endmodule
















module DMI_Master (
  input  wire        PCLK,
  input  wire        PRESETn,

  // DM / TOP request interface
  input  wire        req_valid,
  input  wire        req_write,
  input  wire [6:0]  req_addr,
  input  wire [31:0] req_wdata,
  output reg         req_ready,

  // ===== NEW: system response interface =====
  output reg         sys_resp_valid,
  output reg [31:0]  sys_resp_data,
  output reg [1:0]   sys_resp_op,

  // APB interface
  output reg  [6:0]  PADDR,
  output reg         PSELx,
  output reg         PENABLE,
  output             PWRITE,
  output reg  [31:0] PWDATA,
  input  wire [31:0] PRDATA,
  input  wire        PREADY,
  input  wire        PSLVERR
);


    reg        req_valid_r, req_write_r;
    reg [6:0]  req_addr_r;
    reg [31:0] req_wdata_r;
    reg        PREADY_r;
    reg [31:0] PRDATA_r;
    reg        PSLVERR_r;

    reg PWRITE_r;
    assign PWRITE = PWRITE_r;

    
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            req_valid_r   <= 1'b0 ;
            req_write_r   <= 1'b0 ;
            req_addr_r    <= 7'b0 ;
            req_wdata_r   <= 32'h0;
            PREADY_r      <= 1'b0 ;
            PRDATA_r      <= 32'h0;
            PSLVERR_r     <= 1'b0 ;
        end else begin
            req_valid_r   <= req_valid;
            req_write_r   <= req_write;
            req_addr_r    <= req_addr ;
            req_wdata_r   <= req_wdata;
            PREADY_r      <= PREADY   ;
            PRDATA_r      <= PRDATA   ;
            PSLVERR_r     <= PSLVERR  ;
        end
    end

    





  // -------------------------------------------------
  // FSM states
  // -------------------------------------------------
  parameter [1:0] IDLE   = 2'b00,
                  SETUP  = 2'b01,
                  ACCESS1 = 2'b10;

  reg [1:0] present_state, next_state;

  // -------------------------------------------------
  // 1) State register
  // -------------------------------------------------
  always @(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn)
      present_state <= IDLE;
    else
      present_state <= next_state;
  end

  // -------------------------------------------------
  // 2) Next-state logic (combinational)
  // -------------------------------------------------
  always @(req_valid_r,present_state,PREADY_r) begin

    next_state = present_state;

    case (present_state)
      IDLE:
        if (req_valid_r)
          next_state = SETUP;

      SETUP:
        next_state = ACCESS1;

      ACCESS1:
        if (PREADY_r)
          next_state = IDLE;

      default:
        next_state = IDLE;
    endcase
  end

   

  // -------------------------------------------------
  // 3) Output + datapath logic
  // -------------------------------------------------
 // always @(PSLVERR_r,PREADY_r,PREADY_r,PRDATA_r,present_state,req_valid_r,req_addr_r,req_wdata_r,req_write_r) begin
 always@(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn) begin
      // APB
      PSELx         <= 1'b0;
      PENABLE       <= 1'b0;
      PWRITE_r        <= 1'b0;
      PADDR         <= 7'b0;
      PWDATA        <= 32'h0;

      // Request side
      req_ready     <= 1'b0;
     

      // System response
      sys_resp_valid <= 1'b0;
      sys_resp_data  <= 32'h0;
      sys_resp_op    <= 2'b00;
   end else begin
      // defaults (1-cycle pulses)
      req_ready      <= 1'b0;
      sys_resp_valid <= 1'b0;

      case (present_state)
        IDLE: begin
          PSELx   <= 1'b0;
          PENABLE <= 1'b0;

          if (req_valid_r) begin
            PADDR    <= req_addr_r;
            PWDATA   <= req_wdata_r;
            PWRITE_r <= req_write_r;
          end
        end

        SETUP: begin
          PSELx   <= 1'b1;
          PENABLE <= 1'b0;
        end

        ACCESS1: begin
          PSELx    <= 1'b1;
          PENABLE  <= 1'b1;

          if (PREADY_r) begin
            PSELx   <= 1'b0;
            PENABLE <= 1'b0;

            req_ready      <= 1'b1;
            sys_resp_valid <= 1'b1;
 
             if (!PWRITE_r) begin
              sys_resp_data <= PRDATA_r;
            end else begin
              sys_resp_data <= 32'h0;
            end


            if (PSLVERR_r)
              sys_resp_op <= 2'b11;   // ERROR
          
            else
              sys_resp_op <= 2'b00;   // OK

            end
        end

         default: begin
          PSELx   <= 1'b0;
          PENABLE <= 1'b0;
          PADDR   <= 7'b0;
          sys_resp_op  <=2'b0;
          sys_resp_data <=32'h0;
          PWRITE_r       <= 1'b0;
          PWDATA        <= 32'h0;

      // Request side
         req_ready      <= 1'b0;
         sys_resp_valid  <= 1'b0;
      end

      endcase
    end
end



endmodule




/*
module DM_ace (
    input            dbg_clk,
    input            dbg_resetn,

    
    input            cmd_write_pulse,
    input  [31:0]    command,

    
    input            hart_halted,

 
    input            pb_done,

   
    output reg       execute_progbuf,

  
    output reg       abstract_busy,
    output    [2:0] abstract_cmderr
);

    //registration of input signals
    reg         cmd_write_pulse_r;
    reg [31:0]  command_r;
    reg         hart_halted_r;
    reg         pb_done_r;

    reg [2:0] abstract_cmderr_r;
    assign abstract_cmderr = abstract_cmderr_r;

    always@(posedge dbg_clk or negedge dbg_resetn) begin
        if(!dbg_resetn) begin
           cmd_write_pulse_r <=1'b0 ; 
           command_r         <=32'h0;
           hart_halted_r     <=1'b0 ;
           pb_done_r         <=1'b0 ;
         end
         else begin
           cmd_write_pulse_r  <= cmd_write_pulse;
           command_r          <= command;
           hart_halted_r      <= hart_halted;
           pb_done_r          <= pb_done;
          end
        end


    parameter cmdtype_access_reg = 8'h00;

   
    parameter st_idle = 2'd0;
    parameter st_busy = 2'd1;
    parameter st_wait = 2'd2;

    reg [1:0] state;
    reg [1:0] next_state;

    
    wire [7:0] cmdtype;
    assign cmdtype = command_r[31:24];

      

  
    always @(posedge dbg_clk or negedge dbg_resetn) begin
        if (!dbg_resetn) begin
            state            <= st_idle;
            abstract_busy    <= 1'b0;
            abstract_cmderr_r  <= 3'b000;
            execute_progbuf  <= 1'b0;
        end else begin
            state <= next_state;

            
            execute_progbuf <= 1'b0;
            abstract_cmderr_r <= abstract_cmderr_r;

            case (state)

                
                st_idle: begin
                    abstract_busy <= 1'b0;

                    if (cmd_write_pulse_r) begin
                        if (cmdtype == cmdtype_access_reg && hart_halted_r) begin
                            abstract_busy   <= 1'b1;
                            abstract_cmderr_r <= 3'b000;
                            execute_progbuf <= 1'b1;
                        end
                        else if (cmdtype != cmdtype_access_reg) begin
                            abstract_cmderr_r <= 3'b010;   
                        end
                        else if (!hart_halted_r) begin
                            abstract_cmderr_r <= 3'b100;   
                        end
                    end
                end

              
                st_busy: begin
                    abstract_busy <= 1'b1;
                end

               
                st_wait: begin
                    abstract_busy <= 1'b1;

                    if (pb_done_r) begin
                        abstract_busy <= 1'b0;
                    end
                end

                default: begin
                    abstract_busy   <= 1'b0;
                    abstract_cmderr_r <= 3'b000;
                end

            endcase
        end
    end


    
    always @(state,cmd_write_pulse_r,pb_done_r,cmdtype,hart_halted_r) begin
        next_state = state;

        case (state)

            st_idle: begin
                if (cmd_write_pulse_r &&
                    cmdtype == cmdtype_access_reg &&
                    hart_halted_r)
                    next_state = st_busy;
            end

            st_busy: begin
                next_state = st_wait;
            end

            st_wait: begin
                if (pb_done_r)
                    next_state = st_idle;
            end

            default: begin
                next_state = st_idle;
            end

        endcase
    end

endmodule
*/

module DM_ace (
    input             dbg_clk,
    input             dbg_resetn,

    input             cmd_write_pulse,
    input   [31:0]    command,
    input             hart_halted,
    input             pb_done,

    output reg        execute_progbuf,
    output reg        abstract_busy,
    output      [2:0] abstract_cmderr
);

    // registration of input signals
    reg [31:0] command_r;
    reg        hart_halted_r;
    reg        pb_done_r;
	reg cmd_write_pulse_r;

    reg [2:0] abstract_cmderr_r;
    assign abstract_cmderr = abstract_cmderr_r;

    // edge detection for cmd_write_pulse
    reg cmd_write_pulse_d;
    wire cmd_write_edge = cmd_write_pulse & ~cmd_write_pulse_d;

    always @(posedge dbg_clk or negedge dbg_resetn) begin
        if(!dbg_resetn) begin
			cmd_write_pulse_r <= 1'b0;
            cmd_write_pulse_d <= 1'b0;
            command_r         <= 32'h0;
            hart_halted_r     <= 1'b0;
            pb_done_r         <= 1'b0;
        end else begin
		    cmd_write_pulse_r <= cmd_write_pulse;
            cmd_write_pulse_d <= cmd_write_pulse;
            command_r         <= command;
            hart_halted_r     <= hart_halted;
            pb_done_r         <= pb_done;
        end
    end

    parameter cmdtype_access_reg = 8'h00;

    parameter st_idle = 2'd0;
    parameter st_busy = 2'd1;
    parameter st_wait = 2'd2;

    reg [1:0] state;
    reg [1:0] next_state;

    wire [7:0] cmdtype;
    assign cmdtype = command_r[31:24];

    always @(posedge dbg_clk or negedge dbg_resetn) begin
        if (!dbg_resetn) begin
            state             <= st_idle;
            abstract_busy     <= 1'b0;
            abstract_cmderr_r <= 3'b000;
            execute_progbuf   <= 1'b0;
        end else begin
            state <= next_state;

            execute_progbuf   <= 1'b0; // default
            abstract_cmderr_r <= abstract_cmderr_r; // sticky

            case (state)
                st_idle: begin
                    abstract_busy <= 1'b0;
                    if (cmd_write_edge) begin
                        if (cmdtype == cmdtype_access_reg && hart_halted_r) begin
                            abstract_busy     <= 1'b1;
                            abstract_cmderr_r <= 3'b000;
                            execute_progbuf   <= 1'b1;
                        end else if (cmdtype != cmdtype_access_reg) begin
                            abstract_cmderr_r <= 3'b010;
                        end else if (!hart_halted_r) begin
                            abstract_cmderr_r <= 3'b100;
                        end
                    end
                end

                st_busy: begin
                    abstract_busy <= 1'b1;
                end

                st_wait: begin
                    abstract_busy <= 1'b1;
                    if (pb_done_r) begin
                        abstract_busy <= 1'b0;
                    end
                end

                default: begin
                    abstract_busy     <= 1'b0;
                    abstract_cmderr_r <= 3'b000;
                end
            endcase
        end
    end

    always @(state,cmd_write_edge,cmdtype,cmdtype_access_reg,hart_halted_r,pb_done_r) begin
        next_state = state;
        case (state)
            st_idle: begin
                if (cmd_write_edge &&
                    cmdtype == cmdtype_access_reg &&
                    hart_halted_r)
                    next_state = st_busy;
            end

            st_busy: begin
                next_state = st_wait;
            end

            st_wait: begin
                if (pb_done_r)
                    next_state = st_idle;
            end

            default: begin
                next_state = st_idle;
            end
        endcase
    end

endmodule


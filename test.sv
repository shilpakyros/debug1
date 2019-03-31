
module tb_all;

  // -------------------------------------------------
  // JTAG
  // -------------------------------------------------
  logic tck, tms, tdi, trst_n;
  wire  tdo;

  // Debug / System
  logic dbg_clk, dbg_resetn;
  logic PCLK, PRESETn;

  // Outputs
  wire pb_insn_valid;
  wire [31:0] pb_insn;
  wire hart_running, hart_halted, hart_reset;

  // -------------------------------------------------
  // DUT
  // -------------------------------------------------
  debug_module dut (
    .tck(tck),
    .tms(tms),
    .tdi(tdi),
    .trst_n(trst_n),
    .tdo(tdo),

    .dbg_clk(dbg_clk),
    .dbg_resetn(dbg_resetn),

    .PCLK(PCLK),
    .PRESETn(PRESETn),

    .pb_insn_valid(pb_insn_valid),
    .pb_insn(pb_insn),
    .hart_running(hart_running),
    .hart_halted(hart_halted),
    .hart_reset(hart_reset)
  );

  // -------------------------------------------------
  // CLOCKS
  // -------------------------------------------------
  always #5  tck     = ~tck;
  always #10 dbg_clk = ~dbg_clk;
  always #7  PCLK    = ~PCLK;

  // -------------------------------------------------
  // JTAG TICK (drive before posedge)
  // -------------------------------------------------
  task tick;
    @(negedge tck);
  endtask

  // -------------------------------------------------
  // TAP RESET
  // -------------------------------------------------
  task tap_reset;
    begin
      tms = 1;
      repeat(6) tick();
      tms = 0;
      tick();
    end
  endtask

  // -------------------------------------------------
  // GOTO SHIFT IR
  // -------------------------------------------------
  task goto_shift_ir;
    begin
      tms=1; tick(); // select DR
      tms=1; tick(); // select IR
      tms=0; tick(); // capture IR
      tms=0; tick(); // shift IR
    end
  endtask

  // -------------------------------------------------
  // GOTO SHIFT DR
  // -------------------------------------------------
  task goto_shift_dr;
    begin
      tms=1; tick(); // select DR
      tms=0; tick(); // capture DR
      tms=0; tick(); // shift DR
    end
  endtask

  // -------------------------------------------------
  // IR SCAN (LSB FIRST)
  // -------------------------------------------------
  task ir_scan(input logic [4:0] ir);
    int i;
    begin
      goto_shift_ir();

      for (i = 0; i < 5; i++) begin
        tdi = ir[i];            // LSB FIRST
        tms = (i == 4);         // exit on last bit
        tick();
      end

      tms=1; tick(); // update IR
      tms=0; tick(); // idle
    end
  endtask

  // -------------------------------------------------
  // DMI DR SCAN 
  // 
  // -------------------------------------------------
  task dmi_dr_scan(
    input logic [6:0]  addr,
    input logic [31:0] data,
    input logic [1:0]  op
  );
    int i;
    logic [40:0] dr;

    begin
      dr = {addr,data,op};

      goto_shift_dr();

      for (i = 0; i < 41; i++) begin
        tdi = dr[i];           // LSB FIRST
        tms = (i == 40);       // exit on last bit
        tick();
      end

      tms=1; tick(); // update DR
      tms=0; tick(); // idle
    end
  endtask

  // -------------------------------------------------
  // GLOBAL RESET
  // -------------------------------------------------
  task global_reset;
    begin
      trst_n     = 0;
      dbg_resetn = 0;
      PRESETn    = 0;

      #50;

      trst_n     = 1;
      dbg_resetn = 1;
      PRESETn    = 1;
    end
  endtask

  // -------------------------------------------------
  // TEST SEQUENCE
  // -------------------------------------------------
  initial begin

    // INIT
    tck = 0; tms = 1; tdi = 0;
    dbg_clk = 0; PCLK = 0;

    trst_n = 0;
    dbg_resetn = 0;
    PRESETn = 0;

    #100;

    trst_n = 1;
    dbg_resetn = 1;
    PRESETn = 1;

    // TAP RESET
    tap_reset();

    // SELECT DMI
    ir_scan(5'h11);

    // ======================================================
    // WRITE
    // ====================================================== 
      //  dmi_dr_scan(7'h20,32'h93AC71E2,2'b10);
       // repeat(50) @(posedge dbg_clk);

        dmi_dr_scan(7'h04,32'h4F1008D9,2'b10);
        repeat(50) @(posedge dbg_clk);

		dmi_dr_scan(7'h05,32'h4F0988D9,2'b10);
        repeat(50) @(posedge dbg_clk);

		dmi_dr_scan(7'h06,32'h400008D9,2'b10);
        repeat(50) @(posedge dbg_clk);

dmi_dr_scan(7'h07,32'h4F120009,2'b10);
        repeat(50) @(posedge dbg_clk);


        dmi_dr_scan(7'h0C,32'hC37E205A,2'b10);
        repeat(50) @(posedge dbg_clk);

        dmi_dr_scan(7'h0D,32'h81D4FE33,2'b10);
        repeat(50) @(posedge dbg_clk);

        dmi_dr_scan(7'h23,32'hD55E4421,2'b10);
        repeat(50) @(posedge dbg_clk);







    // ======================================================
    // READ REQUEST
    // ======================================================
       
      // dmi_dr_scan(7'h20,32'h00000000,2'b01); 
        //repeat(50) @(posedge dbg_clk);

        dmi_dr_scan(7'h07,32'h00000000,2'b01);
        repeat(50) @(posedge dbg_clk);

		 dmi_dr_scan(7'h05,32'h00000000,2'b01);
        repeat(50) @(posedge dbg_clk);
 dmi_dr_scan(7'h06,32'h00000000,2'b01);
        repeat(50) @(posedge dbg_clk);
 dmi_dr_scan(7'h04,32'h00000000,2'b01);
        repeat(50) @(posedge dbg_clk);


        dmi_dr_scan(7'h0C,32'h0000000,2'b01);
        repeat(50) @(posedge dbg_clk);

        dmi_dr_scan(7'h0D,32'h00000,2'b01);
        repeat(50) @(posedge dbg_clk);

        dmi_dr_scan(7'h23,32'h00000000,2'b01);
        repeat(50) @(posedge dbg_clk);


            


    #200;


    $finish;
  end

  // -------------------------------------------------
  // WAVES
  // -------------------------------------------------
  initial begin
    $shm_open("wave.shm");
    $shm_probe("ACTMF");
  end

endmodule


/*
module tb_all;

  // -------------------------------------------------
  // JTAG
  // -------------------------------------------------
  logic tck, tms, tdi, trst_n;
  wire  tdo;

  // -------------------------------------------------
  // Debug / System
  // -------------------------------------------------
  logic dbg_clk, dbg_resetn;
  logic PCLK, PRESETn;

  // -------------------------------------------------
  // Outputs
  // -------------------------------------------------
  wire        pb_insn_valid;
  wire [31:0] pb_insn;
  wire        hart_running;
  wire        hart_halted;
  wire        hart_reset;

  // -------------------------------------------------
  // DUT
  // -------------------------------------------------
  debug_module dut (

    .tck        (tck),
    .tms        (tms),
    .tdi        (tdi),
    .trst_n     (trst_n),
    .tdo        (tdo),

    .dbg_clk    (dbg_clk),
    .dbg_resetn (dbg_resetn),

    .PCLK       (PCLK),
    .PRESETn    (PRESETn),

    .pb_insn_valid (pb_insn_valid),
    .pb_insn       (pb_insn),

    .hart_running  (hart_running),
    .hart_halted   (hart_halted),
    .hart_reset    (hart_reset)
  );

  // -------------------------------------------------
  // CLOCKS
  // -------------------------------------------------
  always #5  tck     = ~tck;
  always #10 dbg_clk = ~dbg_clk;
  always #7  PCLK    = ~PCLK;

  // -------------------------------------------------
  // JTAG TICK
  // -------------------------------------------------
  task tick;
    @(negedge tck);
  endtask

  // -------------------------------------------------
  // TAP RESET
  // -------------------------------------------------
  task tap_reset;
    begin
      tms = 1;
      repeat(6) tick();

      tms = 0;
      tick();
    end
  endtask

  // -------------------------------------------------
  // GOTO SHIFT IR
  // -------------------------------------------------
  task goto_shift_ir;
    begin
      tms = 1; tick(); // Select-DR
      tms = 1; tick(); // Select-IR
      tms = 0; tick(); // Capture-IR
      tms = 0; tick(); // Shift-IR
    end
  endtask

  // -------------------------------------------------
  // GOTO SHIFT DR
  // -------------------------------------------------
  task goto_shift_dr;
    begin
      tms = 1; tick(); // Select-DR
      tms = 0; tick(); // Capture-DR
      tms = 0; tick(); // Shift-DR
    end
  endtask

  // -------------------------------------------------
  // IR SCAN (LSB FIRST)
  // -------------------------------------------------
  task ir_scan(input logic [4:0] ir);

    integer i;

    begin

      goto_shift_ir();

      for(i=0; i<5; i=i+1) begin

        tdi = ir[i];

        if(i == 4)
          tms = 1;
        else
          tms = 0;

        tick();

      end

      // UPDATE-IR
      tms = 1;
      tick();

      // IDLE
      tms = 0;
      tick();

    end

  endtask

  // -------------------------------------------------
  // BYPASS DR SCAN
  // -------------------------------------------------
  task bypass_scan(input logic bypass_in);

begin

    goto_shift_dr();

    // stay one cycle in shift_dr
    tdi = bypass_in;
    tms = 0;
    tick();

    // now exit
    tms = 1;
    tick();

    // update_dr
    tms = 1;
    tick();

    // idle
    tms = 0;
    tick();

end

endtask

   // -------------------------------------------------
  // GLOBAL RESET
  // -------------------------------------------------
  task global_reset;

    begin

      trst_n      = 0;
      dbg_resetn  = 0;
      PRESETn     = 0;

      #50;

      trst_n      = 1;
      dbg_resetn  = 1;
      PRESETn     = 1;

    end

  endtask

  // -------------------------------------------------
  // TEST SEQUENCE
  // -------------------------------------------------
  initial begin

    // INIT
    tck = 0;
    tms = 1;
    tdi = 0;

    dbg_clk = 0;
    PCLK    = 0;

    trst_n      = 0;
    dbg_resetn  = 0;
    PRESETn     = 0;

    #100;

    trst_n      = 1;
    dbg_resetn  = 1;
    PRESETn     = 1;

    // -------------------------------------------------
    // RESET TAP
    // -------------------------------------------------
    tap_reset();

    // -------------------------------------------------
    // SELECT BYPASS INSTRUCTION
    // -------------------------------------------------
    ir_scan(5'h1F);

    // -------------------------------------------------
    // BYPASS TESTS
    // -------------------------------------------------
    bypass_scan(1'b1);
    bypass_scan(1'b0);
    bypass_scan(1'b1);
    bypass_scan(1'b1);
    bypass_scan(1'b0);

    #200;

    $display("BYPASS TEST COMPLETED");

    $finish;

  end

  // -------------------------------------------------
  // WAVES
  // -------------------------------------------------
  initial begin
    $shm_open("wave.shm");
    $shm_probe("ACTMF");
  end

endmodule
*/



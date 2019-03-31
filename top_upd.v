module debug_module (
    // jtag pins
    input  wire        tck,
    input  wire        tms,
    input  wire        tdi,
    input  wire        trst_n,
    output wire        tdo,

  
    // system clock domain
     
    // system / dm interface
  

    input  wire         dbg_clk,
    input  wire         dbg_resetn,
    
    input wire          PCLK,
    input wire          PRESETn,
//....................................................
    output wire        pb_insn_valid,
    output wire        [31:0] pb_insn,


    output wire        hart_running,
    output wire        hart_halted,
    output wire        hart_reset



);
   

    // ------------------------------------------------------------
    // tap controller signals
    // ------------------------------------------------------------
    wire capture_ir;
    wire shift_ir;
    wire update_ir;
    wire capture_dr;
    wire shift_dr;
    wire update_dr;

    // ------------------------------------------------------------
    // ir decode enables
    // ------------------------------------------------------------
    wire dmi_enable;
    wire idcode_enable;
    wire bypass_enable;

    // ------------------------------------------------------------
    // tdo sources
    // ------------------------------------------------------------
    wire ir_tdo;
    wire dmi_tdo;
    wire idcode_tdo;
    wire bypass_tdo;

    // ------------------------------------------------------------
    // dmi data register outputs
    // ------------------------------------------------------------
    wire [6:0]  dtm_dmi_addr;
    wire [31:0] dmi_data;
    wire [1:0]  dtm_dmi_op;
    wire        dmi_req_pulse;

    // ------------------------------------------------------------
    // dmi fsm <-> cdc <-> response buffer
    // ------------------------------------------------------------
    wire        issue_req;
    wire        tck_resp_pulse;
    wire [31:0] tck_resp_data;
    wire [1:0]  tck_resp_op;

    wire        dtm_resp_valid;
    wire [31:0] resp_data;
    wire [1:0]  resp_op;

    wire dmi_busy;
    wire sticky_busy;
    wire sticky_error;

    wire        sys_req_pulse;
    wire [6:0]  sys_req_addr;
    wire [31:0] sys_req_data;
    wire [1:0]  sys_req_op;

    wire        sys_resp_valid;
    wire [31:0] sys_resp_data;
    wire [1:0]  sys_resp_op;


    


    // ------------------------------------------------------------
    // jtag tap controller
    // ------------------------------------------------------------
    jtag_tap_controller u_tap (
        .tck        (tck),
        .tms        (tms),
        .trst_n     (trst_n),
        .capture_ir (capture_ir),
        .shift_ir   (shift_ir),
        .update_ir  (update_ir),
        .capture_dr (capture_dr),
        .shift_dr   (shift_dr),
        .update_dr  (update_dr)
    );

    // ------------------------------------------------------------
    // jtag instruction register
    // ------------------------------------------------------------
    jtag_ir u_ir (
        .tck            (tck),
        .trst_n         (trst_n),
        .capture_ir     (capture_ir),
        .shift_ir       (shift_ir),
        .update_ir      (update_ir),
        .tdi            (tdi),
        .tdo            (ir_tdo),
        .bypass_enable  (bypass_enable),
        .idcode_enable  (idcode_enable),
        .dmi_enable     (dmi_enable)
    );

    // ------------------------------------------------------------
    // bypass data register
    // ------------------------------------------------------------
    DTM_bypass u_bypass (
        .tck        (tck),
        .trst_n     (trst_n),
        .capture_dr (capture_dr & bypass_enable),
        .shift_dr   (shift_dr & bypass_enable), 
        .bypass_enable(bypass_enable),
        .tdi        (tdi),
        .bypass_tdo (bypass_tdo)
    );

    // ------------------------------------------------------------
    // idcode data register
    // ------------------------------------------------------------
    jtag_idcode_dr u_idcode (
        .tck        (tck),
        .trst_n     (trst_n),
        .capture_dr (capture_dr),
        .shift_dr   (shift_dr & idcode_enable),
        .idcode_enable(idcode_enable),
        .tdi        (tdi),
        .idcode_tdo (idcode_tdo)
    );

    // ------------------------------------------------------------
    // dmi data register
    // ------------------------------------------------------------
    dmi_data_register u_dmi_dr (
        .tck            (tck),
        .trst_n         (trst_n),
        .capture_dr     (capture_dr & dmi_enable),
        .shift_dr       (shift_dr & dmi_enable),
        .update_dr      (update_dr & dmi_enable),
        .dmi_enable     (dmi_enable),
        .tdi            (tdi),
        .tdo            (dmi_tdo),
        .dtm_dmi_addr   (dtm_dmi_addr),
        .dmi_data       (dmi_data),
        .dmi_req_pulse  (dmi_req_pulse),
        .dtm_dmi_op     (dtm_dmi_op)
    );

    // ------------------------------------------------------------
    // jtag tdo mux
    // ------------------------------------------------------------
    jtag_tdo_mux u_tdo_mux (
        .tck              (tck),
        .trst_n           (trst_n),
        .shift_ir       (shift_ir),
        .shift_dr       (shift_dr),
        .ir_tdo         (ir_tdo),
        .dmi_tdo        (dmi_tdo),
        .idcode_tdo     (idcode_tdo),
        .bypass_tdo     (bypass_tdo),
        .dmi_enable     (dmi_enable),
        .idcode_enable  (idcode_enable),
        .bypass_enable  (bypass_enable),
        .tdo            (tdo)
    );

    // ------------------------------------------------------------
    // dmi transaction fsm (tck domain)
    // ------------------------------------------------------------
    dmi_transaction_fsm u_dmi_fsm (
        .tck           (tck),
        .trst_n        (trst_n),
        .dmi_req_pulse (dmi_req_pulse),
        .dtm_resp_valid(dtm_resp_valid),
        .resp_op       (resp_op),
        .clr_sticky    (dtm_resp_valid),   
        .dmi_busy      (dmi_busy),
        .sticky_busy   (sticky_busy),
        .sticky_error  (sticky_error),
        .issue_req     (issue_req)
    );

    // ------------------------------------------------------------
    // dmi cdc adapter
    // ------------------------------------------------------------
    DTM_cdc u_cdc (
        .tck            (tck),
        .trst_n         (trst_n),
        .issue_req      (issue_req),
        .dtm_dmi_addr   (dtm_dmi_addr),
        .dmi_data       (dmi_data),
        .dtm_dmi_op     (dtm_dmi_op),

        .tck_resp_pulse (tck_resp_pulse),
        .tck_resp_data  (tck_resp_data),
        .tck_resp_op    (tck_resp_op),

      
        .PCLK           (PCLK),
        .PRESETn        (PRESETn),
        .sys_req_pulse  (sys_req_pulse),
        .sys_req_addr   (sys_req_addr),
        .sys_req_data   (sys_req_data),
        .sys_req_op     (sys_req_op),
        .sys_resp_valid (sys_resp_valid),
        .sys_resp_data  (sys_resp_data),
        .sys_resp_op    (sys_resp_op)

    );

    // ------------------------------------------------------------
    // dmi response buffer (tck domain)
    // ------------------------------------------------------------
    dmi_response_buffer u_resp_buf (
        .tck          (tck),
        .trst_n       (trst_n),
        .resp_write   (tck_resp_pulse),
        .resp_data_in (tck_resp_data),
        .resp_op_in   (tck_resp_op),
        .resp_read    (capture_dr & dmi_enable),
        .resp_data    (resp_data),
        .resp_op      (resp_op),
        .dtm_resp_valid   (dtm_resp_valid)
    );    

    // =====================================================
    // APB signals
    // =====================================================
   // wire        PCLK;
   // wire        PRESETn;
    wire        PSELx;
    wire        PENABLE;
    wire        PWRITE;
    wire [6:0] PADDR;
    wire [31:0] PWDATA;
    wire [31:0] PRDATA;
    wire        PREADY;
    wire        PSLVERR;
   // wire [31:0] req_rdata;
    wire        req_ready;
    wire        req_valid;
    wire        req_write;
    wire [6:0] req_addr;
    wire [31:0] req_wdata;

   
      // =====================================================
    // APB Slave -> DMI Request
    // =====================================================
    wire        apb_req_valid;
    wire        apb_write;
    wire [6:0]  apb_addr;
    wire [31:0] apb_wdata;
    wire        apb_done;
    wire [31:0] apb_rdata;
    wire        apb_error;

    // =====================================================
    // DMI Request (pclk domain)
    // =====================================================
    wire        dmi_req_valid;
    wire [1:0]  dmi_req_op;
    wire [6:0]  dmi_req_addr;
    wire [31:0] dmi_req_wdata;

    wire        resp_valid;
    wire [31:0] resp_rdata;
    wire        resp_error;

    wire        dm_busy;
    wire        dm_busy_en;

    // =====================================================
    // CDC -> Debug dom ain
    // =====================================================
    wire [1:0]  dmi_op;
    wire        dmi_valid;
    wire [6:0]  dmi_addr;
    wire [31:0] dmi_wdata;

      wire        sel_data;
      wire        sel_dmcontrol;
      wire        sel_dmstatus;
      wire        sel_hartinfo;
      wire        sel_abstractcs;
      wire        sel_command;
      wire        sel_abstractauto;
      wire        sel_progbuf;
      wire        sel_haltsum0;
      wire        sel_invalid_addr;
     wire        resp_valid_dbg;
     wire [31:0] resp_rdata_dbg;
     wire        resp_error_dbg;
    wire        abstract_busy;
    // =====================================================
    // APB MASTER
    // =====================================================
    DMI_Master u_apb_master (
        .PCLK       (PCLK),
        .PRESETn    (PRESETn),

        .req_valid  (req_valid),
        .req_write  (req_write),
        .req_addr   (req_addr),
        .req_wdata  (req_wdata),
        .req_ready  (req_ready),

     

        .sys_resp_valid (sys_resp_valid),
        .sys_resp_data  (sys_resp_data),
        .sys_resp_op    (sys_resp_op),


        .PSELx      (PSELx),
        .PENABLE    (PENABLE),
        .PWRITE     (PWRITE),
        .PADDR      (PADDR),
        .PWDATA     (PWDATA),
        .PRDATA     (PRDATA),
        .PREADY     (PREADY),
        .PSLVERR    (PSLVERR)
    );

    // =====================================================
    // APB SLAVE
    // =====================================================
    DMI_Slave u_apb_slave (
        .PCLK          (PCLK),
        .PRESETn       (PRESETn),

        .PSELx         (PSELx),
        .PENABLE       (PENABLE),
        .PWRITE        (PWRITE),
        .PADDR         (PADDR),
        .PWDATA        (PWDATA),
        .PRDATA        (PRDATA),
        .PREADY        (PREADY),
        .PSLVERR       (PSLVERR),

        .apb_req_valid (apb_req_valid),
        .apb_write     (apb_write),
        .apb_addr      (apb_addr),
        .apb_wdata     (apb_wdata),
        .apb_done      (apb_done),
        .apb_rdata     (apb_rdata),
        .apb_error     (apb_error)
    );

    // =====================================================
    // DMI REQUEST
    // =====================================================
    dmi_request u_dmi_request (
        .PCLK          (PCLK),
        .PRESETn       (PRESETn),

        .apb_req_valid (apb_req_valid),
        .apb_write     (apb_write),
        .apb_addr      (apb_addr),
        .apb_wdata     (apb_wdata),
        .apb_done      (apb_done),
        .apb_rdata     (apb_rdata),
        .apb_error     (apb_error),

        .dmi_req_valid (dmi_req_valid),
        .dmi_req_op    (dmi_req_op),
        .dmi_req_addr  (dmi_req_addr),
        .dmi_req_wdata (dmi_req_wdata),

        .resp_valid    (resp_valid),
        .resp_rdata    (resp_rdata),
        .resp_error    (resp_error),

        .dm_busy       (dm_busy)
    );

    // =====================================================
    // CDC ADAPTER
    // =====================================================
    dmi_adapter u_cdc_adapter (
        .PCLK           (PCLK),
        .PRESETn        (PRESETn),
        .dbg_clk        (dbg_clk),
        .dbg_resetn     (dbg_resetn),

        .dmi_req_valid  (dmi_req_valid),
        .dmi_req_op     (dmi_req_op),
        .dmi_req_addr   (dmi_req_addr),
        .dmi_req_wdata  (dmi_req_wdata),

        .resp_valid     (resp_valid),
        .resp_rdata     (resp_rdata),
        .resp_error     (resp_error),

        .dmi_valid         (dmi_valid),
        .dmi_op         (dmi_op),
        .dmi_addr       (dmi_addr),
        .dmi_wdata      (dmi_wdata),

        .resp_valid_dbg (resp_valid_dbg),
        .resp_rdata_dbg (resp_rdata_dbg),
        .resp_error_dbg (resp_error_dbg)
        
    );

    // =====================================================
    // DECODER
    // =====================================================
    dmi_address_decoder u_decoder (

        .dmi_addr       (dmi_addr),
        .dmi_valid      (dmi_valid),

        .sel_data      (sel_data),
        .sel_dmcontrol      (sel_dmcontrol),
        .sel_dmstatus      (sel_dmstatus),
        .sel_hartinfo      (sel_hartinfo),
        .sel_abstractcs      (sel_abstractcs),
        .sel_command      (sel_command),
        .sel_abstractauto      (sel_abstractauto),
        .sel_progbuf      (sel_progbuf),
        .sel_haltsum0      (sel_haltsum0),
        .sel_invalid_addr      (sel_invalid_addr)

    );

    // =====================================================
    // 2FF SYNC (dm_busy_en -> dm_busy)
    // =====================================================
    sync_2ff u_dm_busy_sync (
        .PCLK   (PCLK),
        .PRESETn  (PRESETn),
        .dm_busy_en   (dm_busy_en),
        .dm_busy  (dm_busy)
    );



 
   
assign req_valid = sys_req_pulse;
assign req_addr  = sys_req_addr;
assign req_wdata = sys_req_data   ;
assign req_write = (sys_req_op==2'b10);  


    /* =========================================================
       DMI / CDC INPUTS
       ========================================================= */
     // wire [31:0] dmi_wdata;
     // wire [1:0]  dmi_op;

     /* wire        sel_data;
      wire        sel_dmcontrol;
      wire        sel_dmstatus;
      wire        sel_hartinfo;
      wire        sel_abstractcs;
      wire        sel_command;
      wire        sel_abstractauto;
      wire        sel_progbuf;
      wire        sel_haltsum0;
      wire        sel_invalid_addr;*/
      wire [3:0]  progbuf_index;
      wire [3:0]  data_index;

    /* =========================================================
       OUTPUTS TO DMI / CDC
       ========================================================= */
    /* wire        resp_valid_dbg;
     wire [31:0] resp_rdata_dbg;
     wire        resp_error_dbg;*/


    /* =========================================================
       INTERNAL WIRES
       ========================================================= */

    /* ---- Reset wires ---- */
    wire dm_reset;
    wire hartreset;

    /* ---- DM control ---- */
    wire haltreq;
    wire resethaltreq;
    wire resumereq;
    wire ndmreset;
    wire dmactive;

    /* ---- Command path ---- */
    wire        cmd_write_pulse;
    wire [31:0] command;

    /* ---- Abstract engine ---- */
    //wire        abstract_busy;
    wire [2:0]  abstract_cmderr;
    wire        execute_progbuf;

    /* ---- Program buffer ---- */
    wire        pb_done;

    /* ---- Program buffer storage ---- */
    wire [31:0] progbuf0,  progbuf1,  progbuf2,  progbuf3;
    wire [31:0] progbuf4,  progbuf5,  progbuf6,  progbuf7;
    wire [31:0] progbuf8,  progbuf9,  progbuf10, progbuf11;
    wire [31:0] progbuf12, progbuf13, progbuf14, progbuf15;

    /* =========================================================
       RESET CONTROL LOGIC
       ========================================================= */
    dm_reset_ctrl u_dm_reset_ctrl (
        .dbg_clk    (dbg_clk),
        .dbg_resetn (dbg_resetn),
        .dmactive   (dmactive),
        .ndmreset   (ndmreset),
        .dm_reset   (dm_reset),
        .hartreset  (hartreset)
    );

    /* =========================================================
       DEBUG MODULE REGISTER FILE
       ========================================================= */
    DM_reg u_dm_regfile (
        .dbg_clk      (dbg_clk),
        .dbg_resetn   (dbg_resetn),

        /* DMI */
        .dmi_wdata    (dmi_wdata),
        .dmi_op       (dmi_op),

        /* Decoder selects */
        .sel_data         (sel_data),
        .sel_dmcontrol    (sel_dmcontrol),
        .sel_dmstatus     (sel_dmstatus),
        .sel_hartinfo     (sel_hartinfo),
        .sel_abstractcs   (sel_abstractcs),
        .sel_command      (sel_command),
        .sel_abstractauto (sel_abstractauto),
        .sel_progbuf      (sel_progbuf),
        .sel_haltsum0     (sel_haltsum0),
        .sel_invalid_addr (sel_invalid_addr),

        .progbuf_index (progbuf_index),
        .data_index    (data_index),

        /* From other DM blocks */
        .hart_halted     (hart_halted),
        .abstract_busy  (abstract_busy),
        .abstract_cmderr(abstract_cmderr),

        /* Response to DMI */
        .resp_valid_dbg (resp_valid_dbg),
        .resp_rdata_dbg (resp_rdata_dbg),
        .resp_error_dbg (resp_error_dbg),

        /* Control outputs */
        .haltreq         (haltreq),
        .resethaltreq         (resethaltreq),
        .resumereq      (resumereq),
        .ndmreset       (ndmreset),
        .dmactive       (dmactive),
        .cmd_write_pulse(cmd_write_pulse),
        .command        (command),

        /* Program buffer storage */
        .progbuf0 (progbuf0),   .progbuf1 (progbuf1),
        .progbuf2 (progbuf2),   .progbuf3 (progbuf3),
        .progbuf4 (progbuf4),   .progbuf5 (progbuf5),
        .progbuf6 (progbuf6),   .progbuf7 (progbuf7),
        .progbuf8 (progbuf8),   .progbuf9 (progbuf9),
        .progbuf10(progbuf10),  .progbuf11(progbuf11),
        .progbuf12(progbuf12),  .progbuf13(progbuf13),
        .progbuf14(progbuf14),  .progbuf15(progbuf15)
    );

    /* =========================================================
       ABSTRACT COMMAND ENGINE
       ========================================================= */
    DM_ace u_ace (
        .dbg_clk         (dbg_clk),
        .dbg_resetn      (~dm_reset),
        .cmd_write_pulse (cmd_write_pulse),
        .command         (command),
        .hart_halted     (hart_halted),
        .pb_done         (pb_done),
        .execute_progbuf (execute_progbuf),
        .abstract_busy   (abstract_busy),
        .abstract_cmderr (abstract_cmderr)
    );

    /* =========================================================
       PROGRAM BUFFER
       ========================================================= */
    dm_program_buffer u_program_buffer (
        .dbg_clk        (dbg_clk),
        .dbg_resetn     (~dm_reset),
        .execute_progbuf(execute_progbuf),
        .hart_halted    (hart_halted),

        .progbuf0 (progbuf0),   .progbuf1 (progbuf1),
        .progbuf2 (progbuf2),   .progbuf3 (progbuf3),
        .progbuf4 (progbuf4),   .progbuf5 (progbuf5),
        .progbuf6 (progbuf6),   .progbuf7 (progbuf7),
        .progbuf8 (progbuf8),   .progbuf9 (progbuf9),
        .progbuf10(progbuf10),  .progbuf11(progbuf11),
        .progbuf12(progbuf12),  .progbuf13(progbuf13),
        .progbuf14(progbuf14),  .progbuf15(progbuf15),

        .pb_insn       (pb_insn),
        .pb_insn_valid (pb_insn_valid),
        .pb_done       (pb_done)
    );

    /* =========================================================
       HART CONTROL FSM
       ========================================================= */
    hart_fsm u_hart_fsm (
        .dbg_clk      (dbg_clk),
        .dbg_resetn   (dbg_resetn),
        .hartreset    (hartreset),
        .haltreq      (haltreq),
        .resumereq    (resumereq),
        .resethaltreq (resethaltreq),
        .ebreak       (1'b0),
        .hart_running (hart_running),
        .hart_halted  (hart_halted),
        .hart_reset   (hart_reset)
    );
assign progbuf_index  ={dmi_addr[3:0]};
assign data_index = {dmi_addr[3:0]-4'h4};
assign dm_busy_en  =abstract_busy;
endmodule






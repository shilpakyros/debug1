module sync_2ff (
    input  wire PCLK,
    input  wire PRESETn,
    input  wire dm_busy_en,
    output wire dm_busy
);

    reg ff1, ff2;

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            ff1 <= 1'b0;
            ff2 <= 1'b0;
        end else begin
            ff1 <= dm_busy_en;
            ff2 <= ff1;
        end
    end

    assign dm_busy = ff2;

endmodule






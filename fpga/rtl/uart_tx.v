// uart_tx.v
// 8N1 UART verici. start = 1 ve busy = 0 iken data alinir ve gonderilir.
`timescale 1ns / 1ps
`default_nettype none

module uart_tx #(
    parameter CLKS_PER_BIT = 234
) (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire [7:0] data,
    output reg        tx,
    output reg        busy
);

    localparam CW = $clog2(CLKS_PER_BIT + 1);

    reg [9:0]    frame;      // {stop, data[7:0], start}
    reg [3:0]    bit_idx;
    reg [CW-1:0] cnt;

    always @(posedge clk) begin
        if (rst) begin
            tx      <= 1'b1;
            busy    <= 1'b0;
            frame   <= 10'h3FF;
            bit_idx <= 0;
            cnt     <= 0;
        end else begin
            if (!busy) begin
                tx <= 1'b1;
                if (start) begin
                    frame   <= {1'b1, data, 1'b0};
                    busy    <= 1'b1;
                    bit_idx <= 0;
                    cnt     <= 0;
                    tx      <= 1'b0;          // baslangic biti hemen
                end
            end else begin
                if (cnt == CLKS_PER_BIT - 1) begin
                    cnt <= 0;
                    if (bit_idx == 4'd9) begin
                        busy <= 1'b0;
                        tx   <= 1'b1;
                    end else begin
                        bit_idx <= bit_idx + 1'b1;
                        tx      <= frame[bit_idx + 1];
                    end
                end else begin
                    cnt <= cnt + 1'b1;
                end
            end
        end
    end

endmodule

`default_nettype wire

// uart_rx.v
// 8N1 UART alici. Her bit CLKS_PER_BIT saat cevrimi surer.
// Giris iki flip-flop ile senkronlanir, her bit ortasindan orneklenir.
// Dur biti 0 gelirse (cerceve hatasi) bayt atilir.
`timescale 1ns / 1ps
`default_nettype none

module uart_rx #(
    parameter CLKS_PER_BIT = 234   // 27 MHz / 115200 ~ 234
) (
    input  wire       clk,
    input  wire       rst,
    input  wire       rx,
    output reg  [7:0] data,
    output reg        valid      // 1 cevrimlik darbe
);

    localparam CW = $clog2(CLKS_PER_BIT + 1);
    localparam [1:0] S_IDLE = 2'd0, S_START = 2'd1, S_DATA = 2'd2, S_STOP = 2'd3;

    reg rx_m = 1'b1, rx_s = 1'b1;
    always @(posedge clk) begin
        rx_m <= rx;
        rx_s <= rx_m;
    end

    reg [1:0]    state;
    reg [CW-1:0] cnt;
    reg [2:0]    bit_idx;
    reg [7:0]    shreg;

    always @(posedge clk) begin
        if (rst) begin
            state   <= S_IDLE;
            cnt     <= 0;
            bit_idx <= 0;
            shreg   <= 8'd0;
            data    <= 8'd0;
            valid   <= 1'b0;
        end else begin
            valid <= 1'b0;
            case (state)
                S_IDLE: begin
                    cnt     <= 0;
                    bit_idx <= 0;
                    if (rx_s == 1'b0) state <= S_START;
                end
                S_START: begin
                    // Baslangic bitinin ortasinda hala 0 mi?
                    if (cnt == (CLKS_PER_BIT / 2) - 1) begin
                        cnt <= 0;
                        state <= (rx_s == 1'b0) ? S_DATA : S_IDLE;
                    end else begin
                        cnt <= cnt + 1'b1;
                    end
                end
                S_DATA: begin
                    if (cnt == CLKS_PER_BIT - 1) begin
                        cnt   <= 0;
                        shreg <= {rx_s, shreg[7:1]};   // LSB once gelir
                        if (bit_idx == 3'd7) begin
                            state <= S_STOP;
                        end
                        bit_idx <= bit_idx + 1'b1;
                    end else begin
                        cnt <= cnt + 1'b1;
                    end
                end
                S_STOP: begin
                    if (cnt == CLKS_PER_BIT - 1) begin
                        cnt   <= 0;
                        state <= S_IDLE;
                        if (rx_s == 1'b1) begin
                            data  <= shreg;
                            valid <= 1'b1;
                        end
                    end else begin
                        cnt <= cnt + 1'b1;
                    end
                end
            endcase
        end
    end

endmodule

`default_nettype wire

// seq_divider.v
// Isaretsiz, sirali (restoring) bolucu.
// quotient = floor(dividend / divisor), remainder = dividend mod divisor
// Gecikme: start'tan sonra DW + 1 saat cevrimi. divisor = 0 ise sonuc tanimsizdir;
// cagiran modul bu durumu engellemelidir (centroid.v engeller).
`timescale 1ns / 1ps
`default_nettype none

module seq_divider #(
    parameter DW = 36,   // bolunen bit genisligi
    parameter VW = 20    // bolen bit genisligi
) (
    input  wire          clk,
    input  wire          rst,
    input  wire          start,
    input  wire [DW-1:0] dividend,
    input  wire [VW-1:0] divisor,
    output reg           busy,
    output reg           done,       // sonuc hazir oldugunda 1 cevrimlik darbe
    output reg  [DW-1:0] quotient,
    output reg  [VW-1:0] remainder
);

    reg [DW-1:0] q;
    reg [VW:0]   r;
    reg [VW-1:0] d;
    reg [$clog2(DW+1)-1:0] cnt;

    wire [VW:0] r_shift = {r[VW-1:0], q[DW-1]};
    wire [VW:0] diff    = r_shift - {1'b0, d};
    wire        ge      = (r_shift >= {1'b0, d});

    always @(posedge clk) begin
        if (rst) begin
            busy      <= 1'b0;
            done      <= 1'b0;
            q         <= {DW{1'b0}};
            r         <= {(VW+1){1'b0}};
            d         <= {VW{1'b0}};
            cnt       <= 0;
            quotient  <= {DW{1'b0}};
            remainder <= {VW{1'b0}};
        end else begin
            done <= 1'b0;
            if (start && !busy) begin
                q    <= dividend;
                r    <= {(VW+1){1'b0}};
                d    <= divisor;
                cnt  <= DW;
                busy <= 1'b1;
            end else if (busy) begin
                if (ge) begin
                    r <= diff;
                    q <= {q[DW-2:0], 1'b1};
                end else begin
                    r <= r_shift;
                    q <= {q[DW-2:0], 1'b0};
                end
                cnt <= cnt - 1'b1;
                if (cnt == 1) begin
                    busy      <= 1'b0;
                    done      <= 1'b1;
                    quotient  <= ge ? {q[DW-2:0], 1'b1} : {q[DW-2:0], 1'b0};
                    remainder <= ge ? diff[VW-1:0] : r_shift[VW-1:0];
                end
            end
        end
    end

endmodule

`default_nettype wire

// hil_top.v
// Kamera yokken test duzenegi (hardware-in-the-loop, WBS 5.5) - Tang Nano 9K ust modulu.
//
// PC goruntuyu UART ile gonderir, FPGA centroid.v ile hedefin merkezini bulur
// ve sonucu UART ile geri yollar.
//
// PC -> FPGA paketi:  0xA5, esik, W*H piksel (satir satir, 8 bit gri)
// FPGA -> PC paketi:  0x5A, bayraklar, cx_hi, cx_lo, cy_hi, cy_lo, n_2, n_1, n_0, kontrol
//   bayraklar[0] = found, cx/cy = Q.4 sabit nokta (piksel = deger/16),
//   n = hedef piksel sayisi (24 bit), kontrol = bayt 1..8'in XOR'u
//
// Paket ortasinda TIMEOUT_CYCLES boyunca bayt gelmezse kare iptal edilir ve
// yeni 0xA5 beklenir (PC tarafinda yarim kalan gonderimlere karsi).
//
// LED'ler (Tang Nano 9K'da aktif dusuk):
//   led[0] : calisiyor gostergesi (~1,2 saniyede bir yanip soner)
//   led[1] : son karede hedef bulundu
//   led[2] : her sonucta durum degistirir
//   led[3] : kare aliniyor
//   led[4..5] : kullanilmiyor (sonuk)
`timescale 1ns / 1ps
`default_nettype none

module hil_top #(
    parameter CLK_HZ         = 27_000_000,
    parameter BAUD           = 115_200,
    parameter W              = 160,
    parameter H              = 120,
    parameter TIMEOUT_CYCLES = CLK_HZ / 10   // 100 ms
) (
    input  wire       clk,       // 27 MHz kristal (pin 52)
    input  wire       btn_s1_n,  // S1 butonu, basilinca 0 -> reset (pin 4)
    input  wire       uart_rx,   // pin 18 (BL702 uzerinden USB)
    output wire       uart_tx,   // pin 17
    output wire [5:0] led
);

    localparam CLKS_PER_BIT = CLK_HZ / BAUD;
    localparam XW = 10, YW = 9, FRAC = 4, NW = 20;
    localparam TW = $clog2(TIMEOUT_CYCLES + 1);

    // ---------------- Reset: acilis + buton ----------------
    reg [1:0] btn_sync = 2'b11;
    reg [3:0] por_cnt  = 4'd0;
    reg       rst      = 1'b1;
    always @(posedge clk) begin
        btn_sync <= {btn_sync[0], btn_s1_n};
        if (por_cnt != 4'hF) begin
            por_cnt <= por_cnt + 1'b1;
            rst     <= 1'b1;
        end else begin
            rst     <= ~btn_sync[1];
        end
    end

    // ---------------- UART ----------------
    wire [7:0] rx_data;
    wire       rx_valid;
    uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_rx (
        .clk(clk), .rst(rst), .rx(uart_rx), .data(rx_data), .valid(rx_valid)
    );

    reg        tx_start;
    reg  [7:0] tx_data;
    wire       tx_busy;
    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_tx (
        .clk(clk), .rst(rst), .start(tx_start), .data(tx_data), .tx(uart_tx), .busy(tx_busy)
    );

    // ---------------- Alma durum makinesi ----------------
    localparam [1:0] R_IDLE = 2'd0, R_THR = 2'd1, R_PIX = 2'd2;
    reg [1:0]    rstate;
    reg [7:0]    thresh;
    reg [XW-1:0] px;
    reg [YW-1:0] py;
    reg [TW-1:0] tmo;

    reg       pix_valid;
    reg [7:0] pix;
    reg       sof, eol, eof;

    always @(posedge clk) begin
        if (rst) begin
            rstate <= R_IDLE;
            thresh <= 8'd128;
            px <= 0; py <= 0; tmo <= 0;
            pix_valid <= 1'b0; pix <= 8'd0;
            sof <= 1'b0; eol <= 1'b0; eof <= 1'b0;
        end else begin
            pix_valid <= 1'b0;
            sof <= 1'b0; eol <= 1'b0; eof <= 1'b0;
            case (rstate)
                R_IDLE: begin
                    if (rx_valid && rx_data == 8'hA5) rstate <= R_THR;
                end
                R_THR: begin
                    if (rx_valid) begin
                        thresh <= rx_data;
                        px <= 0; py <= 0; tmo <= 0;
                        rstate <= R_PIX;
                    end
                end
                R_PIX: begin
                    if (rx_valid) begin
                        tmo       <= 0;
                        pix_valid <= 1'b1;
                        pix       <= rx_data;
                        sof       <= (px == 0) && (py == 0);
                        eol       <= (px == W - 1);
                        eof       <= (px == W - 1) && (py == H - 1);
                        if (px == W - 1) begin
                            px <= 0;
                            if (py == H - 1) begin
                                py <= 0;
                                rstate <= R_IDLE;
                            end else begin
                                py <= py + 1'b1;
                            end
                        end else begin
                            px <= px + 1'b1;
                        end
                    end else if (tmo == TIMEOUT_CYCLES - 1) begin
                        rstate <= R_IDLE;          // yarim kare: iptal
                    end else begin
                        tmo <= tmo + 1'b1;
                    end
                end
                default: rstate <= R_IDLE;
            endcase
        end
    end

    // ---------------- Agirlik merkezi ----------------
    wire               res_valid, found;
    wire [XW+FRAC-1:0] cx;
    wire [YW+FRAC-1:0] cy;
    wire [NW-1:0]      count;

    centroid #(.XW(XW), .YW(YW), .SW(32), .NW(NW), .FRAC(FRAC), .MIN_PIX(8)) u_cent (
        .clk(clk), .rst(rst), .thresh(thresh),
        .pix_valid(pix_valid), .pix(pix), .sof(sof), .eol(eol), .eof(eof),
        .res_valid(res_valid), .found(found), .cx(cx), .cy(cy), .count(count)
    );

    // ---------------- Sonuc paketi gonderme ----------------
    reg [7:0] pkt [0:9];
    reg [3:0] tx_idx;
    reg       sending;
    reg       last_found, res_toggle;

    wire [15:0] cx16 = {{(16-XW-FRAC){1'b0}}, cx};
    wire [15:0] cy16 = {{(16-YW-FRAC){1'b0}}, cy};
    wire [23:0] n24  = {{(24-NW){1'b0}}, count};
    wire [7:0]  flags = {7'd0, found};
    wire [7:0]  chk  = flags ^ cx16[15:8] ^ cx16[7:0] ^ cy16[15:8] ^ cy16[7:0]
                     ^ n24[23:16] ^ n24[15:8] ^ n24[7:0];

    integer i;
    always @(posedge clk) begin
        if (rst) begin
            tx_start   <= 1'b0;
            tx_data    <= 8'd0;
            tx_idx     <= 0;
            sending    <= 1'b0;
            last_found <= 1'b0;
            res_toggle <= 1'b0;
            for (i = 0; i < 10; i = i + 1) pkt[i] <= 8'd0;
        end else begin
            tx_start <= 1'b0;
            if (res_valid && !sending) begin
                pkt[0] <= 8'h5A;
                pkt[1] <= flags;
                pkt[2] <= cx16[15:8];
                pkt[3] <= cx16[7:0];
                pkt[4] <= cy16[15:8];
                pkt[5] <= cy16[7:0];
                pkt[6] <= n24[23:16];
                pkt[7] <= n24[15:8];
                pkt[8] <= n24[7:0];
                pkt[9] <= chk;
                sending    <= 1'b1;
                tx_idx     <= 0;
                last_found <= found;
                res_toggle <= ~res_toggle;
            end else if (sending && !tx_busy && !tx_start) begin
                if (tx_idx == 4'd10) begin
                    sending <= 1'b0;
                end else begin
                    tx_data  <= pkt[tx_idx];
                    tx_start <= 1'b1;
                    tx_idx   <= tx_idx + 1'b1;
                end
            end
        end
    end

    // ---------------- LED'ler ----------------
    reg [24:0] hb = 25'd0;
    always @(posedge clk) hb <= hb + 1'b1;

    wire [5:0] led_on = {2'b00, (rstate == R_PIX), res_toggle, last_found, hb[24]};
    assign led = ~led_on;   // aktif dusuk

endmodule

`default_nettype wire

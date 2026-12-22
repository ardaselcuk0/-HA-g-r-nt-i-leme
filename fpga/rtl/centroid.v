// centroid.v
// Akis halinde (kare tamponu olmadan) esikleme + agirlik merkezi hesabi.
//
// Her piksel icin: pix >= thresh ise "hedef pikseli" sayilir.
// Kare boyunca Sx = toplam(x), Sy = toplam(y), N = hedef piksel sayisi biriktirilir.
// Kare sonunda (eof) bolme yapilir:
//     cx = floor(Sx * 2^FRAC / N),  cy = floor(Sy * 2^FRAC / N)
// Yani cikislar FRAC kesir bitli sabit noktadir (FRAC=4 -> 1/16 piksel cozunurluk).
// N < MIN_PIX ise hedef bulunamadi sayilir: found = 0, cx = cy = 0.
//
// Piksel akisi arayuzu (her biri pix_valid ile birlikte gecerli):
//   sof : karenin ilk pikseli
//   eol : satirin son pikseli
//   eof : karenin son pikseli (ayni anda eol de 1 olmalidir)
// pix_valid = 0 olan cevrimler (bosluklar) yok sayilir.
// Kare sonundan bir sonraki eof'a kadar en az (SW+FRAC+2) cevrim olmalidir
// (gercek kameralarda dikey bosluk bundan cok daha uzundur).
`timescale 1ns / 1ps
`default_nettype none

module centroid #(
    parameter XW      = 10,  // x koordinat genisligi (640'a kadar)
    parameter YW      = 9,   // y koordinat genisligi (480'e kadar)
    parameter SW      = 32,  // toplam (Sx, Sy) genisligi
    parameter NW      = 20,  // piksel sayaci genisligi
    parameter FRAC    = 4,   // cikistaki kesir bit sayisi
    parameter MIN_PIX = 8    // hedef sayilmak icin gereken en az piksel
) (
    input  wire               clk,
    input  wire               rst,
    input  wire [7:0]         thresh,
    input  wire               pix_valid,
    input  wire [7:0]         pix,
    input  wire               sof,
    input  wire               eol,
    input  wire               eof,
    output reg                res_valid,  // 1 cevrimlik darbe
    output reg                found,
    output reg  [XW+FRAC-1:0] cx,
    output reg  [YW+FRAC-1:0] cy,
    output reg  [NW-1:0]      count
);

    localparam DW = SW + FRAC;

    // ---------------- Biriktirme asamasi ----------------
    reg [XW-1:0] x;
    reg [YW-1:0] y;
    reg [SW-1:0] sx, sy;
    reg [NW-1:0] n;

    wire [XW-1:0] cur_x = sof ? {XW{1'b0}} : x;
    wire [YW-1:0] cur_y = sof ? {YW{1'b0}} : y;
    wire          hit   = (pix >= thresh);

    wire [SW-1:0] sx_base = sof ? {SW{1'b0}} : sx;
    wire [SW-1:0] sy_base = sof ? {SW{1'b0}} : sy;
    wire [NW-1:0] n_base  = sof ? {NW{1'b0}} : n;

    wire [SW-1:0] sx_next = sx_base + (hit ? {{(SW-XW){1'b0}}, cur_x} : {SW{1'b0}});
    wire [SW-1:0] sy_next = sy_base + (hit ? {{(SW-YW){1'b0}}, cur_y} : {SW{1'b0}});
    wire [NW-1:0] n_next  = n_base  + (hit ? {{(NW-1){1'b0}}, 1'b1}  : {NW{1'b0}});

    // Kare sonu kayitlari
    reg          frame_done;
    reg [SW-1:0] sx_f, sy_f;
    reg [NW-1:0] n_f;

    always @(posedge clk) begin
        if (rst) begin
            x <= 0; y <= 0; sx <= 0; sy <= 0; n <= 0;
            frame_done <= 1'b0;
            sx_f <= 0; sy_f <= 0; n_f <= 0;
        end else begin
            frame_done <= 1'b0;
            if (pix_valid) begin
                sx <= sx_next;
                sy <= sy_next;
                n  <= n_next;
                if (eol) begin
                    x <= {XW{1'b0}};
                    y <= cur_y + 1'b1;
                end else begin
                    x <= cur_x + 1'b1;
                    y <= cur_y;
                end
                if (eof) begin
                    sx_f <= sx_next;
                    sy_f <= sy_next;
                    n_f  <= n_next;
                    frame_done <= 1'b1;
                end
            end
        end
    end

    // ---------------- Bolme asamasi ----------------
    wire          enough = (n_f >= MIN_PIX) && (n_f != 0);
    wire          div_start = frame_done && enough;
    wire [DW-1:0] dvd_x = {sx_f, {FRAC{1'b0}}};
    wire [DW-1:0] dvd_y = {sy_f, {FRAC{1'b0}}};

    wire          bx_busy, by_busy, bx_done, by_done;
    wire [DW-1:0] qx, qy;
    wire [NW-1:0] rx_unused, ry_unused;

    seq_divider #(.DW(DW), .VW(NW)) u_div_x (
        .clk(clk), .rst(rst), .start(div_start),
        .dividend(dvd_x), .divisor(n_f),
        .busy(bx_busy), .done(bx_done), .quotient(qx), .remainder(rx_unused)
    );

    seq_divider #(.DW(DW), .VW(NW)) u_div_y (
        .clk(clk), .rst(rst), .start(div_start),
        .dividend(dvd_y), .divisor(n_f),
        .busy(by_busy), .done(by_done), .quotient(qy), .remainder(ry_unused)
    );

    // Iki bolucu ayni anda baslar ve ayni surede biter.
    always @(posedge clk) begin
        if (rst) begin
            res_valid <= 1'b0;
            found     <= 1'b0;
            cx        <= 0;
            cy        <= 0;
            count     <= 0;
        end else begin
            res_valid <= 1'b0;
            if (frame_done && !enough) begin
                res_valid <= 1'b1;
                found     <= 1'b0;
                cx        <= 0;
                cy        <= 0;
                count     <= n_f;
            end else if (bx_done) begin
                res_valid <= 1'b1;
                found     <= 1'b1;
                cx        <= qx[XW+FRAC-1:0];
                cy        <= qy[YW+FRAC-1:0];
                count     <= n_f;
            end
        end
    end

endmodule

`default_nettype wire

// tb_centroid.v
// centroid.v icin testbench.
// Uyaran dosyasini (MATLAB/Octave uretir) okur, pikselleri araya rastgele
// bosluklar koyarak modulden gecirir ve her karenin sonucunu dosyaya yazar.
//
// Uyaran dosyasi satir formati (hex, 3 hane): {1'b0, sof, eol, eof, pix[7:0]}
// Sonuc dosyasi satir formati (ondalik):      found cx cy count
//
// Kullanim (tests/centroid klasorunden):
//   iverilog -g2012 -o out/sim.vvp ../../fpga/rtl/seq_divider.v ../../fpga/rtl/centroid.v ../../fpga/tb/tb_centroid.v
//   vvp out/sim.vvp +STIM=out/stimulus.hex +RES=out/rtl_results.txt +THRESH=128
`timescale 1ns / 1ps
`default_nettype none

module tb_centroid;

    localparam XW = 10, YW = 9, SW = 32, NW = 20, FRAC = 4, MIN_PIX = 8;
    localparam FRAME_GAP = 200;  // kareler arasi bosluk (bolme icin yeterli)

    reg clk = 1'b0;
    reg rst = 1'b1;
    always #5 clk = ~clk;  // 100 MHz (simulasyon icin onemsiz)

    reg  [7:0] thresh;
    reg        pix_valid = 1'b0;
    reg  [7:0] pix = 8'd0;
    reg        sof = 1'b0, eol = 1'b0, eof = 1'b0;

    wire                res_valid, found;
    wire [XW+FRAC-1:0]  cx;
    wire [YW+FRAC-1:0]  cy;
    wire [NW-1:0]       count;

    centroid #(.XW(XW), .YW(YW), .SW(SW), .NW(NW), .FRAC(FRAC), .MIN_PIX(MIN_PIX)) dut (
        .clk(clk), .rst(rst), .thresh(thresh),
        .pix_valid(pix_valid), .pix(pix), .sof(sof), .eol(eol), .eof(eof),
        .res_valid(res_valid), .found(found), .cx(cx), .cy(cy), .count(count)
    );

    integer fd_in, fd_out, rc, nres, nframes, gap, i, seed;
    reg [11:0] word;
    reg [1023:0] stim_name, res_name;
    reg done_reading;

    // Sonuclari yaz
    always @(posedge clk) begin
        if (res_valid) begin
            $fdisplay(fd_out, "%0d %0d %0d %0d", found, cx, cy, count);
            nres = nres + 1;
        end
    end

    initial begin
        if (!$value$plusargs("STIM=%s", stim_name))   stim_name = "out/stimulus.hex";
        if (!$value$plusargs("RES=%s", res_name))     res_name  = "out/rtl_results.txt";
        if (!$value$plusargs("THRESH=%d", thresh))    thresh    = 8'd128;
        seed = 12345;
        nres = 0; nframes = 0;

        fd_in = $fopen(stim_name, "r");
        if (fd_in == 0) begin
            $display("HATA: uyaran dosyasi acilamadi: %0s", stim_name);
            $finish;
        end
        fd_out = $fopen(res_name, "w");

        repeat (5) @(posedge clk);
        rst <= 1'b0;
        repeat (2) @(posedge clk);

        done_reading = 1'b0;
        while (!done_reading) begin
            rc = $fscanf(fd_in, "%h\n", word);
            if (rc != 1) begin
                done_reading = 1'b1;
            end else begin
                // Rastgele bosluk: ortalama her 8 pikselde bir, 0-3 cevrim
                if (($random(seed) & 7) == 0) begin
                    gap = $random(seed) & 3;
                    for (i = 0; i < gap; i = i + 1) begin
                        @(posedge clk);
                        pix_valid <= 1'b0;
                        sof <= 1'b0; eol <= 1'b0; eof <= 1'b0;
                        pix <= $random(seed);  // gecersiz veri, yok sayilmali
                    end
                end
                @(posedge clk);
                pix_valid <= 1'b1;
                sof <= word[10];
                eol <= word[9];
                eof <= word[8];
                pix <= word[7:0];
                if (word[8]) begin
                    nframes = nframes + 1;
                    @(posedge clk);
                    pix_valid <= 1'b0;
                    sof <= 1'b0; eol <= 1'b0; eof <= 1'b0;
                    repeat (FRAME_GAP) @(posedge clk);
                end
            end
        end

        @(posedge clk);
        pix_valid <= 1'b0;
        repeat (FRAME_GAP) @(posedge clk);
        $fclose(fd_in);
        $fclose(fd_out);
        $display("Simulasyon bitti: %0d kare gonderildi, %0d sonuc alindi.", nframes, nres);
        $finish;
    end

endmodule

`default_nettype wire

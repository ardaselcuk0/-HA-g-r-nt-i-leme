// tb_hil_top.v
// hil_top.v icin testbench: PC'nin rolunu oynar.
// MATLAB/Octave'in urettigi bayt akisini UART cizgisine seri olarak basar,
// FPGA'nin UART cikisini cozer ve gelen baytlari dosyaya yazar.
//
// Benzetimi hizlandirmak icin kucuk parametreler kullanilir:
//   CLKS_PER_BIT = 8, W x H = 32 x 24, zaman asimi = 4000 cevrim.
//
// Bayt dosyasi satir formati (hex): 00..FF = gonderilecek bayt,
//                                   100    = zaman asimindan uzun bekleme
`timescale 1ns / 1ps
`default_nettype none

module tb_hil_top;

    localparam CLK_HZ = 8000, BAUD = 1000;      // CLKS_PER_BIT = 8
    localparam CPB = CLK_HZ / BAUD;
    localparam W = 32, H = 24;
    localparam TMO = 4000;

    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg  rx_line = 1'b1;     // PC -> FPGA
    wire tx_line;            // FPGA -> PC
    wire [5:0] led;
    reg  btn = 1'b1;

    hil_top #(.CLK_HZ(CLK_HZ), .BAUD(BAUD), .W(W), .H(H), .TIMEOUT_CYCLES(TMO)) dut (
        .clk(clk), .btn_s1_n(btn), .uart_rx(rx_line), .uart_tx(tx_line), .led(led)
    );

    // ---------------- PC -> FPGA: bayt gonder ----------------
    task send_byte(input [7:0] b);
        integer k;
        begin
            rx_line = 1'b0;                       // baslangic
            repeat (CPB) @(posedge clk);
            for (k = 0; k < 8; k = k + 1) begin
                rx_line = b[k];
                repeat (CPB) @(posedge clk);
            end
            rx_line = 1'b1;                       // dur
            repeat (CPB) @(posedge clk);
        end
    endtask

    // ---------------- FPGA -> PC: bayt al ----------------
    integer fd_out, nrx;
    reg [7:0] rb;
    integer j;
    initial begin
        nrx = 0;
        forever begin
            @(negedge tx_line);                   // baslangic biti
            repeat (CPB / 2) @(posedge clk);
            if (tx_line == 1'b0) begin
                for (j = 0; j < 8; j = j + 1) begin
                    repeat (CPB) @(posedge clk);
                    rb[j] = tx_line;
                end
                repeat (CPB) @(posedge clk);      // dur biti
                if (tx_line == 1'b1) begin
                    $fdisplay(fd_out, "%02x", rb);
                    nrx = nrx + 1;
                end else begin
                    $display("UYARI: FPGA cikisinda cerceve hatasi");
                end
            end
        end
    end

    // ---------------- Ana akis ----------------
    integer fd_in, rc, nsent;
    reg [11:0] word;
    reg [1023:0] in_name, out_name;
    reg eof_in;

    initial begin
        if (!$value$plusargs("IN=%s", in_name))   in_name  = "out/pc_to_fpga.hex";
        if (!$value$plusargs("OUT=%s", out_name)) out_name = "out/fpga_to_pc.hex";
        fd_in  = $fopen(in_name, "r");
        fd_out = $fopen(out_name, "w");
        if (fd_in == 0) begin
            $display("HATA: giris dosyasi acilamadi: %0s", in_name);
            $finish;
        end

        repeat (50) @(posedge clk);               // acilis reseti bitsin
        nsent = 0;
        eof_in = 1'b0;
        while (!eof_in) begin
            rc = $fscanf(fd_in, "%h\n", word);
            if (rc != 1) begin
                eof_in = 1'b1;
            end else if (word == 12'h100) begin
                repeat (TMO + 500) @(posedge clk);
            end else begin
                send_byte(word[7:0]);
                nsent = nsent + 1;
            end
        end

        // Son paketin gelmesini bekle (10 bayt + pay)
        repeat (CPB * 10 * 14 + 1000) @(posedge clk);
        $fclose(fd_in);
        $fclose(fd_out);
        $display("Simulasyon bitti: %0d bayt gonderildi, %0d bayt alindi.", nsent, nrx);
        $finish;
    end

endmodule

`default_nettype wire

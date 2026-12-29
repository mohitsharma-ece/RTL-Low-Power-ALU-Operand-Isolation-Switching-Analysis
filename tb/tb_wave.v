
`timescale 1ns/1ps
module tb_wave;
    reg        enable;
    reg  [2:0] opcode;
    reg  [7:0] a, b;
    wire [7:0] result, r1, r2, r3;
    wire c0, c1, c2, c3, z0, z1, z2, z3;

    low_power_alu #(8,0) d0 (enable, opcode, a, b, result, c0, z0);
    low_power_alu #(8,1) d1 (enable, opcode, a, b, r1, c1, z1);
    low_power_alu #(8,2) d2 (enable, opcode, a, b, r2, c2, z2);
    low_power_alu #(8,3) d3 (enable, opcode, a, b, r3, c3, z3);

    wire [7:0] base_ar = d0.ar_a, base_lg = d0.lg_a, base_sh = d0.sh_a;
    wire [7:0] glob_ar = d1.ar_a, glob_lg = d1.lg_a, glob_sh = d1.sh_a;
    wire [7:0] and_ar  = d2.ar_a, and_lg  = d2.lg_a, and_sh  = d2.sh_a;
    wire [7:0] lat_ar  = d3.ar_a, lat_lg  = d3.lg_a, lat_sh  = d3.sh_a;

    integer i, k, f;

    task drive;
        input       en;
        input [2:0] op;
        begin
            enable = en; opcode = op;
            #1;
            a = i * 37 + 11; b = i * 91 + 5;
            #9;
            i = i + 1;
        end
    endtask

    task group;
        input [8*16:1] p;
        begin
            $fdisplay(f, "@22");
            $fdisplay(f, "tb_wave.%0s_ar[7:0]", p);
            $fdisplay(f, "tb_wave.%0s_lg[7:0]", p);
            $fdisplay(f, "tb_wave.%0s_sh[7:0]", p);
        end
    endtask

    initial begin
        // Signal layout for GTKWave
        f = $fopen("wave.gtkw", "w");
        $fdisplay(f, "@28\ntb_wave.enable\ntb_wave.opcode[2:0]");
        $fdisplay(f, "@22\ntb_wave.a[7:0]\ntb_wave.result[7:0]");
        $fdisplay(f, "@200\n-BASELINE");       group("base");
        $fdisplay(f, "@200\n-GLOBAL");         group("glob");
        $fdisplay(f, "@200\n-PER_UNIT_AND");   group("and");
        $fdisplay(f, "@200\n-PER_UNIT_LATCH"); group("lat");
        $fclose(f);

        // Load the latches before recording
        i = 1;
        drive(1, 0); drive(1, 2); drive(1, 6);
        $dumpfile("isolation.vcd");
        $dumpvars(1, tb_wave);

        for (k = 0; k < 6; k = k + 1) drive(1, k % 2);        // arithmetic
        for (k = 0; k < 6; k = k + 1) drive(1, 2 + (k % 4));  // logic
        for (k = 0; k < 6; k = k + 1) drive(1, 6 + (k % 2));  // shift
        for (k = 0; k < 8; k = k + 1) drive(0, k);            // disabled
        $finish;
    end
endmodule
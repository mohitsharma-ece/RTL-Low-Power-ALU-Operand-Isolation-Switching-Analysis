`timescale 1ns/1ps
module tb_low_power_alu;
    parameter N = 5000;
    parameter WIDTH = 8;

    reg        enable;
    reg  [2:0] opcode;
    reg  [WIDTH-1:0] a, b;
    wire [WIDTH-1:0] r0, r1, r2, r3;
    wire c0, c1, c2, c3, z0, z1, z2, z3;

    low_power_alu #(WIDTH,0) d0 (enable, opcode, a, b, r0, c0, z0);
    low_power_alu #(WIDTH,1) d1 (enable, opcode, a, b, r1, c1, z1);
    low_power_alu #(WIDTH,2) d2 (enable, opcode, a, b, r2, c2, z2);
    low_power_alu #(WIDTH,3) d3 (enable, opcode, a, b, r3, c3, z3);

    // Unit operand bits and unit output bits of each design
    `define IN(d)  {d.ar_a, d.ar_b, d.lg_a, d.lg_b, d.sh_a}
    `define OUT(d) {d.ar_y, d.lg_y, d.sh_y}

    reg [5*WIDTH-1:0] pi [0:3], po [0:3], ni [0:3], no [0:3];
    integer ti [0:3], tot [0:3];
    integer errors, seed, i, k, m, duty, fd;
    reg [8*32:1] csv;

    function integer ones;
        input [5*WIDTH-1:0] v;
        integer j;
        begin
            ones = 0;
            for (j = 0; j < 5*WIDTH; j = j + 1) ones = ones + v[j];
        end
    endfunction

    task sample;
        begin
            ni[0] = `IN(d0);  ni[1] = `IN(d1);  ni[2] = `IN(d2);  ni[3] = `IN(d3);
            no[0] = `OUT(d0); no[1] = `OUT(d1); no[2] = `OUT(d2); no[3] = `OUT(d3);
        end
    endtask

    // Reference model: {zero, carry, result}
    function [WIDTH+1:0] model;
        input       en;
        input [2:0] op;
        input [WIDTH-1:0] x, y;
        reg [WIDTH-1:0] r;
        reg       c;
        begin
            r = 0; c = 0;
            if (en) case (op)
                3'd0: {c, r} = x + y;
                3'd1: begin r = x - y; c = (x >= y); end
                3'd2: r = x & y;
                3'd3: r = x | y;
                3'd4: r = x ^ y;
                3'd5: r = ~x;
                3'd6: r = x << 1;
                3'd7: r = x >> 1;
            endcase
            model = {en && (r == 0), c, r};
        end
    endfunction

    task apply;
        input       en;
        input [2:0] op;
        input [WIDTH-1:0] x, y;
        reg [WIDTH+1:0] exp;
        begin
            enable = en; opcode = op;
            #1;                  // controls settle before data (latches)
            a = x; b = y;
            #9;
            exp = model(en, op, x, y);
            if ({z0,c0,r0} !== exp || {z1,c1,r1} !== exp ||
                {z2,c2,r2} !== exp || {z3,c3,r3} !== exp) begin
                errors = errors + 1;
                if (errors <= 10)
                    $display("FAIL en=%b op=%b a=%h b=%h", en, op, x, y);
            end
        end
    endtask

    initial begin
        $dumpfile("alu_wave.vcd");
        $dumpvars(0, tb_low_power_alu);
        errors = 0; seed = 1;

        // Directed corner cases (also initialises the latches)
        for (i = 0; i < 8; i = i + 1) begin
            apply(1, i, {WIDTH{1'b0}}, {WIDTH{1'b0}});
            apply(1, i, {WIDTH{1'b1}}, {WIDTH{1'b1}});
            apply(1, i, {WIDTH{1'b1}}, 1);
            apply(1, i, {WIDTH{1'b0}}, 1);
            apply(1, i, {WIDTH/2{2'b10}}, {WIDTH/2{2'b01}});
            apply(0, i, {WIDTH{1'b1}}, {WIDTH{1'b1}});
        end
        $dumpoff;   // keep the VCD small

        $sformat(csv, "results_w%0d.csv", WIDTH);
        fd = $fopen(csv, "w");
        $fwrite(fd, "width,enable_pct,mode,operand_toggles,total_toggles,reduction_pct\n");
        $display("WIDTH=%0d  (0=baseline 1=global 2=unit-AND 3=unit-latch)", WIDTH);
        $display("enable%%  mode  operand   total  total_reduction%%");

        for (k = 0; k < 5; k = k + 1) begin
            case (k)
                0: duty = 10;
                1: duty = 25;
                2: duty = 50;
                3: duty = 75;
                default: duty = 90;
            endcase
            apply(0, 0, 0, 0);
            sample;
            for (m = 0; m < 4; m = m + 1) begin
                pi[m] = ni[m]; po[m] = no[m]; ti[m] = 0; tot[m] = 0;
            end
            for (i = 0; i < N; i = i + 1) begin
                apply(({$random(seed)} % 100) < duty, $random(seed),
                      $random(seed), $random(seed));
                sample;
                for (m = 0; m < 4; m = m + 1) begin
                    ti[m]  = ti[m]  + ones(ni[m] ^ pi[m]);
                    tot[m] = tot[m] + ones(ni[m] ^ pi[m]) + ones(no[m] ^ po[m]);
                    pi[m] = ni[m]; po[m] = no[m];
                end
            end
            for (m = 0; m < 4; m = m + 1) begin
                $display("%6d  %4d  %7d  %6d  %8.1f", duty, m, ti[m], tot[m],
                         100.0*(tot[0]-tot[m])/tot[0]);
                $fwrite(fd, "%0d,%0d,%0d,%0d,%0d,%.1f\n", WIDTH, duty, m,
                        ti[m], tot[m], 100.0*(tot[0]-tot[m])/tot[0]);
            end
        end
        $fclose(fd);

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end

endmodule

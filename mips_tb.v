`timescale 1ns / 1ps

module mips_tb;
    reg         clk;
    reg         rst_n;
    reg  [7:0]  switches;
    wire        pwm_out;
    wire [31:0] pc_out;
    wire [31:0] alu_result;
    integer     trace_file;
    integer     errors;
    reg         trace_enabled;

    mips uut (
        .clk(clk), .rst_n(rst_n), .switches(switches),
        .pwm_out(pwm_out), .pc_out(pc_out), .alu_result(alu_result)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, mips_tb);
        trace_file = $fopen("waveform.csv", "w");
        trace_enabled = 1'b1;
        $fwrite(trace_file, "time_ns,switches,duty,enable,pwm_out,pc\n");
    end

    always @(posedge clk) begin
        if (rst_n && trace_enabled)
            $fwrite(trace_file, "%0d,%0d,%0d,%0d,%0d,%0d\n",
                    $time, switches,
                    uut.u_datapath.u_data_mem.pwm_duty,
                    uut.u_datapath.u_data_mem.pwm_en,
                    pwm_out, pc_out);
    end

    task wait_for_duty;
        input [7:0] expected;
        integer timeout;
        begin
            timeout = 0;
            while ((uut.u_datapath.u_data_mem.pwm_duty !== expected) && timeout < 40) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            if (uut.u_datapath.u_data_mem.pwm_duty !== expected) begin
                $display("FAIL: switches=%0d did not reach duty register", expected);
                errors = errors + 1;
            end else begin
                $display("PASS: switches=%0d -> duty=%0d", expected, expected);
            end
        end
    endtask

    initial begin
        errors = 0;
        switches = 8'd0;
        rst_n = 1'b0;
        repeat (3) @(posedge clk);
        rst_n = 1'b1;

        wait_for_duty(8'd0);
        repeat (300) @(posedge clk);

        switches = 8'd64;
        wait_for_duty(8'd64);
        repeat (300) @(posedge clk);

        switches = 8'd128;
        wait_for_duty(8'd128);
        repeat (300) @(posedge clk);

        switches = 8'd255;
        wait_for_duty(8'd255);
        repeat (300) @(posedge clk);

        // Edge case: switches change faster than one software loop.
        switches = 8'd10;
        repeat (2) @(posedge clk);
        switches = 8'd240;
        wait_for_duty(8'd240);

        // Universal edge case: disabled PWM must stay low.
        force uut.u_datapath.u_data_mem.pwm_en = 1'b0;
        repeat (3) @(posedge clk);
        if (pwm_out !== 1'b0) begin
            $display("FAIL: pwm_out is not low while enable=0");
            errors = errors + 1;
        end else begin
            $display("PASS: enable=0 forces pwm_out low");
        end
        release uut.u_datapath.u_data_mem.pwm_en;

        trace_enabled = 1'b0;
        $fclose(trace_file);
        if (errors == 0) begin
            $display("ALL INTEGRATION TESTS PASSED");
            $finish;
        end else begin
            $display("TEST FAILED: %0d error(s)", errors);
            $fatal(1, "Integration test failed");
        end
    end
endmodule

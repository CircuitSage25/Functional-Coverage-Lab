`timescale 1ns/1ps
module bench;
    bit clk, rst, push, pop;
    logic [7:0] din, dout;
    logic [2:0] level;
    logic wrote, read_ok;
    fifo dut(.*);
    always #5 clk = !clk;
    byte unsigned model[$];
    bit [1:0] operation;
    bit [2:0] prior;
    int hits [0:3][0:4];
    int samples, reads, writes;
    bit corrupt;

    covergroup activity;
        cmd: coverpoint operation {
            bins idle = {0}; bins get = {1}; bins put = {2}; bins both = {3};
        }
        depth: coverpoint prior { bins values[] = {[0:4]}; }
        combinations: cross cmd, depth;
    endgroup
    activity cov;

    task automatic apply_cmd(input bit [1:0] op);
        bit do_pop, do_push;
        byte unsigned expected;
        @(negedge clk);
        prior = level;
        operation = op;
        {push,pop} = op;
        din = 8'(samples*37+11);
        #1;
        if (int'(prior) != model.size()) $fatal(1,"pre-state mismatch");
        do_pop = pop && model.size()!=0;
        expected = dout;
        if (do_pop) begin
            expected = model.pop_front();
            reads++;
        end
        do_push = push && model.size()<4;
        if (do_push) begin
            model.push_back(din);
            writes++;
        end
        if (wrote!==do_push || read_ok!==do_pop) $fatal(1,"accept mismatch");
        cov.sample();
        hits[op][prior]++;
        samples++;
        @(posedge clk);
        #1;
        if (int'(level) != model.size()) $fatal(1,"incorrect level");
        if ((dout ^ ((corrupt && do_pop) ? 8'h1 : 8'h0)) !== expected)
            $fatal(1,"FIFO ordering mismatch");
    endtask

    function automatic int reached();
        int count;
        count = 0;
        foreach (hits[i,j]) if (hits[i][j]>0) count++;
        return count;
    endfunction
    initial begin
        cov = new;
        corrupt = $test$plusargs("CORRUPT");
        $dumpfile("build/trace.vcd");
        $dumpvars(0,bench);
        rst = 1;
        repeat (2) @(posedge clk);
        #1;
        rst = 0;
        repeat (5) apply_cmd(2);
        repeat (5) apply_cmd(1);
        $display("TRACE fill/drain reached %0d of 20 cross bins", reached());
        // Visit each unhit pair from a known occupancy, then drain.
        for (int i=0; i<=4; i++) begin
            while (model.size()<i) apply_cmd(2);
            apply_cmd(0);
            apply_cmd(3);
        end
        while (model.size()!=0) apply_cmd(1);
        for (int i=0;i<4;i++)
            $display("TRACE op=%02b hits=%0d %0d %0d %0d %0d",i[1:0],
                     hits[i][0],hits[i][1],hits[i][2],hits[i][3],hits[i][4]);
        $display("TRACE native covergroup=%0.2f%%",cov.get_inst_coverage());
        if (reached()!=20 || cov.get_inst_coverage() < 99.99 ||
            reads!=writes || level!=0) $fatal(1,"incomplete coverage");
        $display("PASS 20/20 cross bins | %0d samples | %0d writes | %0d ordered reads",
                 samples,writes,reads);
        $finish;
    end
endmodule


`timescale 1ns / 1ps

module tb_apb_subsystem;

    // ------------------------------------------------
    // APB4 SIGNAL DECLARATIONS
    // ------------------------------------------------

    logic        PCLK;
    logic        PRESETn;
    logic [15:0] PADDR;
    logic        PSEL;
    logic        PENABLE;
    logic        PWRITE;
    logic [31:0] PWDATA;
    logic [3:0]  PSTRB;
    logic [2:0]  PPROT;

    logic        PREADY;
    logic [31:0] PRDATA;
    logic        PSLVERR;

    // GPIO signals
    tri [7:0] gpio_pins;
    logic [7:0] gpio_external_value;
    logic       gpio_external_enable;

    // Timer interrupt
    logic [1:0] timer_irq_o;

    // Test result counters
    integer pass_count;
    integer fail_count;

    logic [31:0] read_data;

    // External GPIO driver.
    // High impedance when external drive is disabled.
    assign gpio_pins = gpio_external_enable
                     ? gpio_external_value : 8'hZZ;


    // ------------------------------------------------
    // DUT INSTANTIATION
    // ------------------------------------------------

    apb_subsystem dut (

        .PCLK       (PCLK),
        .PRESETn    (PRESETn),

        .PADDR      (PADDR),
        .PSEL       (PSEL),
        .PENABLE    (PENABLE),
        .PWRITE     (PWRITE),
        .PWDATA     (PWDATA),
        .PSTRB      (PSTRB),
        .PPROT      (PPROT),

        .PREADY     (PREADY),
        .PRDATA     (PRDATA),
        .PSLVERR    (PSLVERR),

        .gpio_pins  (gpio_pins),
        .timer_irq_o(timer_irq_o)
    );


    // ------------------------------------------------
    // CLOCK GENERATION
    // 10 ns clock period
    // ------------------------------------------------

    initial begin
        PCLK = 1'b0;
        forever #5 PCLK = ~PCLK;
    end


    // ------------------------------------------------
    // APB4 WRITE TASK
    // ------------------------------------------------

    task automatic apb_write(
        input logic [15:0] address,
        input logic [31:0] data
    );

        integer timeout_count;

        begin

            // SETUP PHASE
            @(negedge PCLK);

            PADDR   = address;
            PWDATA  = data;
            PWRITE  = 1'b1;
            PSTRB   = 4'b1111;
            PPROT   = 3'b000;
            PSEL    = 1'b1;
            PENABLE = 1'b0;

            // ACCESS PHASE
            @(negedge PCLK);
            PENABLE = 1'b1;

            timeout_count = 0;

            // Wait until transfer completes
            do begin
                @(posedge PCLK);
                timeout_count = timeout_count + 1;
            end
            while ((PREADY !== 1'b1) &&
                   (timeout_count < 20));

            if (PREADY !== 1'b1) begin
                $display(
                    "FAIL: WRITE TIMEOUT at address %h",
                    address
                );
                fail_count = fail_count + 1;
            end
            else if (PSLVERR !== 1'b0) begin
                $display(
                    "FAIL: WRITE ERROR at address %h",
                    address
                );
                fail_count = fail_count + 1;
            end
            else begin
                $display(
                    "PASS: WRITE address=%h data=%h",
                    address, data
                );
                pass_count = pass_count + 1;
            end

            // Return to IDLE
            @(negedge PCLK);

            PSEL    = 1'b0;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PSTRB   = 4'b0000;

        end

    endtask


    // ------------------------------------------------
    // APB4 READ TASK
    // ------------------------------------------------

    task automatic apb_read(
        input  logic [15:0] address,
        output logic [31:0] data
    );

        integer timeout_count;

        begin

            // SETUP PHASE
            @(negedge PCLK);

            PADDR   = address;
            PWRITE  = 1'b0;
            PSTRB   = 4'b0000;
            PPROT   = 3'b000;
            PSEL    = 1'b1;
            PENABLE = 1'b0;

            // ACCESS PHASE
            @(negedge PCLK);
            PENABLE = 1'b1;

            timeout_count = 0;

            // Wait until transfer completes
            do begin
                @(posedge PCLK);
                timeout_count = timeout_count + 1;
            end
            while ((PREADY !== 1'b1) &&
                   (timeout_count < 20));

            if (PREADY !== 1'b1) begin

                data = '0;

                $display(
                    "FAIL: READ TIMEOUT at address %h",
                    address
                );

                fail_count = fail_count + 1;

            end
            else if (PSLVERR !== 1'b0) begin

                data = '0;

                $display(
                    "FAIL: READ ERROR at address %h",
                    address
                );

                fail_count = fail_count + 1;

            end
            else begin

                data = PRDATA;

                $display(
                    "READ: address=%h data=%h",
                    address, data
                );

            end

            // Return to IDLE
            @(negedge PCLK);

            PSEL    = 1'b0;
            PENABLE = 1'b0;

        end

    endtask


    // ------------------------------------------------
    // MAIN TEST SEQUENCE
    // ------------------------------------------------

    initial begin

        // Initialize counters
        pass_count = 0;
        fail_count = 0;

        // Initialize APB signals
        PRESETn = 1'b0;

        PADDR   = 16'h0000;
        PWDATA  = 32'h00000000;
        PWRITE  = 1'b0;
        PSEL    = 1'b0;
        PENABLE = 1'b0;
        PSTRB   = 4'b0000;
        PPROT   = 3'b000;

        // Initialize GPIO external drive
        gpio_external_value  = 8'h00;
        gpio_external_enable = 1'b0;

        $display("------------------------------------");
        $display(" APB4 SUBSYSTEM VERIFICATION STARTED ");
        $display("------------------------------------");

        // Apply reset
        repeat (5) @(negedge PCLK);

        PRESETn = 1'b1;

        repeat (3) @(negedge PCLK);


        // --------------------------------------------
        // TEST 1: GPIO DIRECTION REGISTER
        // GPIO BASE = 0x0000
        // GPIO DIR OFFSET = 0x0000
        // --------------------------------------------

        $display("\nTEST 1: GPIO DIRECTION REGISTER");

        apb_write(16'h0000, 32'h000000FF);

        apb_read(16'h0000, read_data);

        if (read_data == 32'h000000FF) begin
            $display("PASS: GPIO direction readback");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: GPIO direction readback");
            fail_count = fail_count + 1;
        end


        // --------------------------------------------
        // TEST 2: GPIO OUTPUT REGISTER
        // GPIO OUT OFFSET = 0x0004
        // --------------------------------------------

        $display("\nTEST 2: GPIO OUTPUT REGISTER");

        apb_write(16'h0004, 32'h000000A5);

        apb_read(16'h0004, read_data);

        if (read_data == 32'h000000A5) begin
            $display("PASS: GPIO output readback");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: GPIO output readback");
            fail_count = fail_count + 1;
        end


        // --------------------------------------------
        // TEST 3: TIMER COMPARE REGISTER
        // TIMER BASE = 0x1000
        // TIMER COMPARE OFFSET = 0x0008
        // --------------------------------------------

        $display("\nTEST 3: TIMER COMPARE REGISTER");

        apb_write(16'h1008, 32'h00000064);

        apb_read(16'h1008, read_data);

        if (read_data == 32'h00000064) begin
            $display("PASS: Timer compare readback");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: Timer compare readback");
            fail_count = fail_count + 1;
        end


        // --------------------------------------------
        // FINAL TEST SUMMARY
        // --------------------------------------------

        repeat (3) @(negedge PCLK);

        $display("\n------------------------------------");
        $display("       VERIFICATION SUMMARY");
        $display("------------------------------------");

        $display("Total PASS checks : %0d", pass_count);
        $display("Total FAIL checks : %0d", fail_count);

        if (fail_count == 0) begin
            $display("OVERALL RESULT: ALL CHECKS PASSED");
        end
        else begin
            $display("OVERALL RESULT: VERIFICATION FAILED");
        end

        $display("------------------------------------");

        $finish;

    end

endmodule

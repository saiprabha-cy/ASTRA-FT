module formal_watchdog_outputs;

    (* anyconst *) logic clk;
    (* anyconst *) logic reset;
    (* anyconst *) logic heartbeat;

    logic recovery_request;
    logic safe_mode;
    logic system_reset_request;

    logic [1:0] recovery_state;
    logic [31:0] timeout_count;
    logic [31:0] recovery_attempt_count;

    watchdog_recovery_fsm #(
        .HEARTBEAT_TIMEOUT(20),
        .RECOVERY_TIMEOUT(10),
        .MAX_RETRIES(3)
    ) dut (
        .clk(clk),
        .reset(reset),
        .heartbeat(heartbeat),
        .recovery_request(recovery_request),
        .safe_mode(safe_mode),
        .system_reset_request(system_reset_request),
        .recovery_state(recovery_state),
        .timeout_count(timeout_count),
        .recovery_attempt_count(recovery_attempt_count)
    );

    always_comb begin
        // Output relationships directly defined by the RTL.
        assert(recovery_request == (recovery_state == 2'd2));
        assert(system_reset_request == recovery_request);

        // Safe mode is asserted only in IDLE when retries reached limit.
        if (safe_mode)
            assert(recovery_state == 2'd0);

        // Recovery/reset requests must agree.
        assert(recovery_request == system_reset_request);
    end

endmodule

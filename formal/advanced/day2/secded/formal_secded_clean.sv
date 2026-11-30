module formal_secded_clean;

    (* anyconst *) logic [31:0] data_in;

    logic [38:0] encoded_data;
    logic [31:0] decoded_data;
    logic [5:0] syndrome;
    logic detected, corrected, uncorrectable;

    secded_encoder_32 encoder (
        .data_in(data_in),
        .encoded_data(encoded_data)
    );

    secded_decoder_32 decoder (
        .encoded_data(encoded_data),
        .corrected_data(decoded_data),
        .syndrome(syndrome),
        .error_detected(detected),
        .error_corrected(corrected),
        .uncorrectable_error(uncorrectable)
    );

    always_comb begin
        assert(decoded_data == data_in);
        assert(syndrome == 0);
        assert(detected == 0);
        assert(corrected == 0);
        assert(uncorrectable == 0);
    end

endmodule

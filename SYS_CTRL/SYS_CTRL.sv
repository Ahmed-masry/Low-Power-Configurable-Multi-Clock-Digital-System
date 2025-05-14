module SYS_CTRL #(
    parameter DATA_WIDTH = 8 ,  RF_ADDR = 4
) (                                                 
                                                    //inputs 
                                                    //global signal
    input wire                          CLK,
    input wire                          RST,
                                                    // register file signal
    input wire  [DATA_WIDTH - 1 : 0]    RF_RdData ,
    input wire                          RF_RdData_VLD ,
                                                    //alu signals
    input wire  [2*DATA_WIDTH-1 : 0]    ALU_OUT,
    input wire                          ALU_OUT_VLD, 
                                                    // fifo signals
    input wire                          FIFO_FULL,
                                                    //sync signal
    input wire  [DATA_WIDTH - 1 : 0]    UART_RX_DATA,
    input wire                          UART_RX_VLD,
 
                                                    //outputs
                                                    // register file signal
    output reg                          RF_WrEn,
    output reg                          RF_RdEn,
    output reg  [RF_ADDR    - 1 : 0]    RF_Address,
    output reg  [DATA_WIDTH - 1 : 0]    RF_WrData,
                                    
                                                    //alu signals                                           
    output reg                          ALU_EN,
    output reg  [3 :0]                  ALU_FUN,
    output reg                          CLKG_EN,

                                                     // fifo signals
    output reg  [DATA_WIDTH - 1 : 0]    FIFO_WR_DATA,
    output reg                          FIFO_WR_INC
);
    localparam  IDLE                    = 4'b0000;
    localparam  CMD_COMP                = 4'b0001;
    localparam  RF_WRITING              = 4'b0010;
    localparam  RF_WAITING_DATA         = 4'b0011;
    localparam  RF_READING              = 4'b0100;
    localparam  RF_WAITING_VLD          = 4'b0101;
    localparam  ALU_NOP                 = 4'b0110;
    localparam  ALU_WAITING_VLD         = 4'b0111;
    localparam  ALU_WR_IN_FIFO          = 4'b1000;
    localparam  ALU_OP                  = 4'b1001;
    localparam  ALU_WAITING_SEC_OP      = 4'b1010;
    localparam  ALU_WAITING_FUN         = 4'b1011;
   /* typedef enum {
        IDLE,
        CMD_COMP,
        RF_WRITING,
        RF_WAITING_DATA,
        RF_READING,
        RF_WAITING_VLD,
        ALU_WAITING_FUN,
        ALU_WR_IN_FIFO,
        ALU_WAITING_VLD,
        ALU_WAITING_SEC_OP,
        ALU_OP,
        ALU_NOP

    } state_;
    
    state_ n_state, c_state;
    */ 
    reg [3:0]n_state,c_state ;
    reg [7:0] RF_Address_comb;
    always @(posedge CLK, negedge RST) begin
        if (!RST) begin
            c_state <= IDLE;
            RF_Address<= 'b0;
        end else begin
            c_state <= n_state;
            RF_Address<= RF_Address_comb;
        end
    end

    always @(*) begin
        RF_WrEn         = 1'b0;
        RF_RdEn         = 1'b0;
        RF_Address_comb = RF_Address;
        RF_WrData       =  'b0;
        ALU_EN          = 1'b0;
        ALU_FUN         = 'b0;
        CLKG_EN         = 1'b0;
        FIFO_WR_DATA    = 'b0 ;
        FIFO_WR_INC     = 1'b0;
        case (c_state)

            IDLE: begin 
            if (UART_RX_VLD) begin
                n_state     = CMD_COMP;
            end else begin
                RF_Address_comb  = 'b0;
                RF_WrData   = 'b0;
                ALU_FUN     = 'b0;
                FIFO_WR_DATA= 'b0;
                n_state     = IDLE ;
            end
            end    
            CMD_COMP: begin
            if (UART_RX_DATA == 8'hAA)begin
                n_state     = RF_WRITING ;
            end else    if (UART_RX_DATA == 8'hBB)begin
                n_state     = RF_READING ;
            end else    if (UART_RX_DATA == 8'hCC)begin
                n_state     = ALU_OP ;
            end else    if (UART_RX_DATA == 8'hDD)begin
                n_state     = ALU_NOP ;
            end else begin
                n_state     = IDLE ; 
            end
            end
            RF_WRITING:begin
            if (UART_RX_VLD) begin
                RF_Address_comb  = UART_RX_DATA;
                n_state     = RF_WAITING_DATA;
            end else begin
                n_state     = RF_WRITING ;
            end
            end

            RF_WAITING_DATA:begin
            if (UART_RX_VLD) begin
                RF_WrEn     = 1'b1;
                RF_WrData   = UART_RX_DATA;
                n_state     = IDLE;
            end else begin
                n_state     = RF_WAITING_DATA ;
            end 
            end

            RF_READING:begin
            if (UART_RX_VLD) begin
                RF_RdEn     = 1'b0;
                RF_Address_comb  = UART_RX_DATA;
                n_state     = RF_WAITING_VLD;
            end else begin
                n_state     = RF_READING;
            end 
            end

            RF_WAITING_VLD:begin
            RF_RdEn     = 1'b1;
            if (RF_RdData_VLD && !FIFO_FULL ) begin
                FIFO_WR_INC = 1'b1;
                FIFO_WR_DATA= RF_RdData;
                n_state     = IDLE;
            end else begin
                RF_RdEn     = 1'b1;
                n_state     = RF_WAITING_VLD ;
            end 
            end

            ALU_NOP:begin
            if (UART_RX_VLD) begin
                CLKG_EN     = 1'b1;
                ALU_EN      = 1'b1;
                ALU_FUN     = UART_RX_DATA[3:0];
                n_state     = ALU_WAITING_VLD;
            end else begin
                n_state     = ALU_NOP;
            end
            end

            ALU_OP:begin
            RF_Address_comb  = 8'h00;
            if (UART_RX_VLD) begin
                CLKG_EN     = 1'b0;
                RF_WrEn     = 1'b1;
                RF_WrData   = UART_RX_DATA;
                n_state     = ALU_WAITING_SEC_OP;
            end else begin
                n_state     = ALU_OP;
            end
            end

            ALU_WAITING_SEC_OP:begin
             RF_Address_comb  = 8'h01;
            if (UART_RX_VLD) begin
                CLKG_EN     = 1'b0;
                RF_WrEn     = 1'b1;
                
                RF_WrData   = UART_RX_DATA;
                n_state     = ALU_WAITING_FUN;
            end else begin
                n_state     = ALU_WAITING_SEC_OP;
            end
            end

            ALU_WAITING_FUN:begin
            if (UART_RX_VLD) begin
                CLKG_EN     = 1'b1;
                ALU_EN      = 1'b1;
                ALU_FUN     = UART_RX_DATA[3:0];
                n_state     = ALU_WAITING_VLD;
            end else begin
                n_state     = ALU_WAITING_FUN;
            end
            end

            ALU_WAITING_VLD:begin
            if (ALU_OUT_VLD && !FIFO_FULL) begin
                CLKG_EN     = 1'b0;
                ALU_EN      = 1'b0;
                FIFO_WR_INC = 1'b1;
                FIFO_WR_DATA= ALU_OUT[7:0];
                n_state     = ALU_WR_IN_FIFO;
            end else begin
                CLKG_EN     = 1'b1;
                ALU_EN      = 1'b1;
                ALU_FUN     = UART_RX_DATA[3:0];
                n_state     = ALU_WAITING_VLD;
            end
            end

            ALU_WR_IN_FIFO:begin
                CLKG_EN     = 1'b0;
                ALU_EN      = 1'b0;
                FIFO_WR_INC = 1'b1;
                FIFO_WR_DATA= ALU_OUT[15:8];
                n_state     = IDLE;
            end

            default: begin
                RF_WrEn     = 1'b0;
                RF_RdEn     = 1'b0;
                RF_Address_comb  =  'b0;
                RF_WrData   =  'b0;
                ALU_EN      = 1'b0;
                ALU_FUN     =  'b0;
                CLKG_EN     = 1'b0;
                FIFO_WR_DATA=  'b0;
                FIFO_WR_INC = 1'b0;
                n_state     = IDLE;
            end

        endcase
    end
    

endmodule
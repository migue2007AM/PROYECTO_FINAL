-- ============================================================================
-- MÓDULO: Top_entity.vhd
-- DESCRIPCIÓN: Integración estructural dividida en:
--              1. Address Path (addr_*): PC->ROM, saltos CU->PC, CU->Regs/RAM.
--              2. Data Path (data_*): ROM->IR->CU, ALU<->BancoRegs (lazo cerrado)
--                 y ALU->RAM->CU->Salidas.
--              3. Control Path y demás señales (ctrl_*, reloj, reset y salidas).
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;

ENTITY Top_entity IS
    GENERIC (
        F_CLK_HZ : INTEGER := 50000000;
        F_CPU_HZ : INTEGER := 8
    );
    PORT (
        clk      : IN  STD_LOGIC;
        rst_n    : IN  STD_LOGIC;
        sw_modo  : IN  STD_LOGIC;
        sw_luz   : IN  STD_LOGIC;
        sw_vent  : IN  STD_LOGIC;
        out_luz  : OUT STD_LOGIC;
        out_vent : OUT STD_LOGIC
    );
END Top_entity;

ARCHITECTURE structural OF Top_entity IS

    COMPONENT divisor_frecuencia IS
        GENERIC (
            FININ : INTEGER := 50000000;
            FOUT  : INTEGER := 1
        );
        PORT (
            clk_in  : IN  STD_LOGIC;
            reset   : IN  STD_LOGIC;
            clk_out : OUT STD_LOGIC
        );
    END COMPONENT;

    COMPONENT ProgramCounter IS
        PORT (
            clk     : IN  STD_LOGIC;
            rst_n   : IN  STD_LOGIC;
            pc_inc  : IN  STD_LOGIC;
            pc_load : IN  STD_LOGIC;
            data_in : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);
            pc_out  : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)
        );
    END COMPONENT;

    COMPONENT ROM IS
        PORT (
            address  : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);
            data_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)
        );
    END COMPONENT;

    COMPONENT IR IS
        PORT (
            clk     : IN  STD_LOGIC;
            rst_n   : IN  STD_LOGIC;
            ir_load : IN  STD_LOGIC;
            data_in : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);
            ir_out  : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)
        );
    END COMPONENT;

    COMPONENT BancoRegistros IS
        PORT (
            clk       : IN  STD_LOGIC;
            rst_n     : IN  STD_LOGIC;
            reg_we    : IN  STD_LOGIC;
            sel_a     : IN  STD_LOGIC_VECTOR(1 DOWNTO 0);
            sel_b     : IN  STD_LOGIC_VECTOR(1 DOWNTO 0);
            data_in   : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);
            reg_a_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
            reg_b_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)
        );
    END COMPONENT;

    COMPONENT ControlUnit IS -- <<< CAMBIO: Sin entrada desde BancoRegistros ni desde ALU
        PORT (
            clk         : IN  STD_LOGIC;
            rst_n       : IN  STD_LOGIC;
            ir_in       : IN  STD_LOGIC_VECTOR(7 downto 0);
            sw_in       : IN  STD_LOGIC_VECTOR(2 downto 0);
            ram_data_in : IN  STD_LOGIC_VECTOR(7 downto 0);
            pc_inc      : OUT STD_LOGIC;
            pc_load     : OUT STD_LOGIC;
            pc_target   : OUT STD_LOGIC_VECTOR(7 downto 0);
            ir_load     : OUT STD_LOGIC;
            reg_we      : OUT STD_LOGIC;
            reg_sel_a   : OUT STD_LOGIC_VECTOR(1 downto 0);
            reg_sel_b   : OUT STD_LOGIC_VECTOR(1 downto 0);
            cu_dato_alu : OUT STD_LOGIC_VECTOR(7 downto 0);
            alu_sel     : OUT STD_LOGIC_VECTOR(3 downto 0);
            ram_we      : OUT STD_LOGIC;
            ram_addr    : OUT STD_LOGIC_VECTOR(7 downto 0);
            salidas_en  : OUT STD_LOGIC;
            cu_out_led  : OUT STD_LOGIC;
            cu_out_vent : OUT STD_LOGIC
        );
    END COMPONENT;

    COMPONENT ALU IS
        PORT (
            dato_in  : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);
            reg_a_in : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);
            reg_b_in : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);
            ALU_Sel  : IN  STD_LOGIC_VECTOR(3 DOWNTO 0);
            res_led  : OUT STD_LOGIC;
            res_vent : OUT STD_LOGIC;
            Zero     : OUT STD_LOGIC
        );
    END COMPONENT;

    COMPONENT RAM IS
        PORT (
            clk      : IN  STD_LOGIC;
            ram_we   : IN  STD_LOGIC;
            address  : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);
            data_in  : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);
            data_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)
        );
    END COMPONENT;


    -- A. ADDRESS PATH
    SIGNAL addr_pc_to_rom     : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL addr_pc_target     : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL addr_cu_to_reg_a   : STD_LOGIC_VECTOR(1 DOWNTO 0);
    SIGNAL addr_cu_to_reg_b   : STD_LOGIC_VECTOR(1 DOWNTO 0);
    SIGNAL addr_cu_to_ram     : STD_LOGIC_VECTOR(7 DOWNTO 0);

    -- B. DATA PATH
    SIGNAL data_rom_to_ir     : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL data_ir_to_cu      : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL data_sw_to_cu      : STD_LOGIC_VECTOR(2 DOWNTO 0);
    SIGNAL data_cu_to_alu     : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL data_alu_res_led   : STD_LOGIC;
    SIGNAL data_alu_res_vent  : STD_LOGIC;
    SIGNAL data_alu_out       : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL data_reg_a_to_alu  : STD_LOGIC_VECTOR(7 DOWNTO 0); -- Va EXCLUSIVAMENTE a ALU.reg_a_in
    SIGNAL data_reg_b_to_alu  : STD_LOGIC_VECTOR(7 DOWNTO 0); -- Va EXCLUSIVAMENTE a ALU.reg_b_in
    SIGNAL data_ram_to_cu     : STD_LOGIC_VECTOR(7 DOWNTO 0); -- Único retorno hacia ControlUnit
    SIGNAL data_cu_out_led    : STD_LOGIC;
    SIGNAL data_cu_out_vent   : STD_LOGIC;

    -- C. CONTROL PATH Y DEMÁS SEÑALES
    SIGNAL clk_cpu            : STD_LOGIC;
    SIGNAL rst_div            : STD_LOGIC;
    SIGNAL ctrl_pc_inc        : STD_LOGIC;
    SIGNAL ctrl_pc_load       : STD_LOGIC;
    SIGNAL ctrl_ir_load       : STD_LOGIC;
    SIGNAL ctrl_reg_we        : STD_LOGIC;
    SIGNAL ctrl_alu_sel       : STD_LOGIC_VECTOR(3 DOWNTO 0);
    SIGNAL ctrl_alu_zero      : STD_LOGIC;
    SIGNAL ctrl_ram_we        : STD_LOGIC;
    SIGNAL ctrl_salidas_en    : STD_LOGIC;
    SIGNAL r_luz              : STD_LOGIC := '0';
    SIGNAL r_vent             : STD_LOGIC := '0';

BEGIN
    rst_div       <= NOT rst_n;
    data_sw_to_cu <= sw_vent & sw_luz & sw_modo;
    data_alu_out  <= "00000" & data_alu_res_vent & data_alu_res_led & ctrl_alu_zero;

    U_DIV : divisor_frecuencia
        GENERIC MAP (
            FININ => F_CLK_HZ,
            FOUT  => F_CPU_HZ
        )
        PORT MAP (
            clk_in  => clk,
            reset   => rst_div,
            clk_out => clk_cpu
        );

    U_PC : ProgramCounter
        PORT MAP (
            clk     => clk_cpu,
            rst_n   => rst_n,
            pc_inc  => ctrl_pc_inc,
            pc_load => ctrl_pc_load,
            data_in => addr_pc_target,
            pc_out  => addr_pc_to_rom
        );

    U_ROM : ROM
        PORT MAP (
            address  => addr_pc_to_rom,
            data_out => data_rom_to_ir
        );

    U_IR : IR
        PORT MAP (
            clk     => clk_cpu,
            rst_n   => rst_n,
            ir_load => ctrl_ir_load,
            data_in => data_rom_to_ir,
            ir_out  => data_ir_to_cu
        );

    -- Lazo cerrado: recibe SOLO de ALU y entrega SOLO hacia ALU
    U_REGS : BancoRegistros
        PORT MAP (
            clk       => clk_cpu,
            rst_n     => rst_n,
            reg_we    => ctrl_reg_we,
            sel_a     => addr_cu_to_reg_a,
            sel_b     => addr_cu_to_reg_b,
            data_in   => data_alu_out,
            reg_a_out => data_reg_a_to_alu,
            reg_b_out => data_reg_b_to_alu
        );

    -- Recibe resultados ÚNICAMENTE desde RAM (data_ram_to_cu) e instrucciones desde IR
    U_CU : ControlUnit
        PORT MAP (
            clk         => clk_cpu,
            rst_n       => rst_n,
            ir_in       => data_ir_to_cu,
            sw_in       => data_sw_to_cu,
            ram_data_in => data_ram_to_cu,
            pc_inc      => ctrl_pc_inc,
            pc_load     => ctrl_pc_load,
            pc_target   => addr_pc_target,
            ir_load     => ctrl_ir_load,
            reg_we      => ctrl_reg_we,
            reg_sel_a   => addr_cu_to_reg_a,
            reg_sel_b   => addr_cu_to_reg_b,
            cu_dato_alu => data_cu_to_alu,
            alu_sel     => ctrl_alu_sel,
            ram_we      => ctrl_ram_we,
            ram_addr    => addr_cu_to_ram,
            salidas_en  => ctrl_salidas_en,
            cu_out_led  => data_cu_out_led,
            cu_out_vent => data_cu_out_vent
        );

    U_ALU : ALU
        PORT MAP (
            dato_in  => data_cu_to_alu,
            reg_a_in => data_reg_a_to_alu,
            reg_b_in => data_reg_b_to_alu,
            ALU_Sel  => ctrl_alu_sel,
            res_led  => data_alu_res_led,
            res_vent => data_alu_res_vent,
            Zero     => ctrl_alu_zero
        );

    U_RAM : RAM
        PORT MAP (
            clk      => clk_cpu,
            ram_we   => ctrl_ram_we,
            address  => addr_cu_to_ram,
            data_in  => data_alu_out,
            data_out => data_ram_to_cu
        );

    PROCESS (clk_cpu, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            r_luz  <= '0';
            r_vent <= '0';
        ELSIF rising_edge(clk_cpu) THEN
            IF ctrl_salidas_en = '1' THEN
                r_luz  <= data_cu_out_led;
                r_vent <= data_cu_out_vent;
            END IF;
        END IF;
    END PROCESS;

    out_luz  <= r_luz;
    out_vent <= r_vent;

END structural;

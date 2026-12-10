-- ============================================================================
-- MODULO: Top_entity.vhd
-- DESCRIPCIÃ“N: IntegraciÃ³n estructural dividida en:
--              1. Address Path (addr_*): PC->ROM, saltos CU->PC, CU->Regs/RAM.
--              2. Data Path (data_*): ROM->IR->CU, ALU<->BancoRegs (lazo cerrado)
--                 y ALU->RAM->CU->Salidas.
--              3. Control Path y demÃ¡s seÃ±ales (ctrl_*, reloj, reset y salidas).
-- ============================================================================
LIBRARY ieee;  
USE ieee.std_logic_1164.ALL;  

ENTITY Top_entity IS  
    GENERIC (
        F_CLK_HZ : INTEGER := 50000000;  -- Frecuencia de entrada de la FPGA (50 MHz).
        F_CPU_HZ : INTEGER := 8  -- Frecuencia de trabajo deseada para la CPU.
    );  
    PORT (
        clk      : IN  STD_LOGIC;  -- Entrada del reloj principal.
        rst_n    : IN  STD_LOGIC;  -- Reset general activo en bajo.
        sw_modo  : IN  STD_LOGIC;  -- Entrada del switch de modo (manual/automatico).
        sw_luz   : IN  STD_LOGIC;  -- Entrada del switch de luz.
        sw_vent  : IN  STD_LOGIC;  -- Entrada del switch de ventilador.
        out_luz  : OUT STD_LOGIC;  -- Salida fisica hacia la luz/LED.
        out_vent : OUT STD_LOGIC  -- Salida fisica hacia el ventilador.
    );  
END Top_entity;  

ARCHITECTURE structural OF Top_entity IS  

    COMPONENT divisor_frecuencia IS  
        GENERIC (
            FININ : INTEGER := 50000000;  -- Frecuencia de entrada del divisor.
            FOUT  : INTEGER := 1  -- Frecuencia de salida del divisor.
        );  
        PORT (
            clk_in  : IN  STD_LOGIC;  -- Entrada de reloj del divisor.
            reset   : IN  STD_LOGIC;  -- Entrada de reset del divisor.
            clk_out : OUT STD_LOGIC  -- Salida de reloj dividido.
        );  
    END COMPONENT;  

    COMPONENT ProgramCounter IS  
        PORT (
            clk     : IN  STD_LOGIC;  -- Entrada de reloj.
            rst_n   : IN  STD_LOGIC;  -- Reset activo en bajo.
            pc_inc  : IN  STD_LOGIC;  -- Control para incrementar el PC.
            pc_load : IN  STD_LOGIC;  -- Control para cargar una direccion en el PC.
            data_in : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Entrada de dato/direccion de 8 bits.
            pc_out  : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)  -- Salida con la direccion actual del PC.
        );  
    END COMPONENT; 

    COMPONENT ROM IS 
        PORT (
            address  : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Direccion de lectura de la memoria.
            data_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)  -- Dato/instruccion leido desde la ROM.
        );  
    END COMPONENT;  

    COMPONENT IR IS  
        PORT (
            clk     : IN  STD_LOGIC;  -- Entrada de reloj.
            rst_n   : IN  STD_LOGIC;  -- Reset activo en bajo.
            ir_load : IN  STD_LOGIC;  -- Control para cargar el IR.
            data_in : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Entrada de dato/direccion de 8 bits.
            ir_out  : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)  -- Salida de la instruccion almacenada.
        );  
    END COMPONENT;  

    COMPONENT BancoRegistros IS  
        PORT (
            clk       : IN  STD_LOGIC;  -- Entrada de reloj.
            rst_n     : IN  STD_LOGIC;  -- Reset activo en bajo.
            reg_we    : IN  STD_LOGIC;  -- Habilitacion de escritura en registros.
            sel_a     : IN  STD_LOGIC_VECTOR(1 DOWNTO 0);  -- Selector del registro A.
            sel_b     : IN  STD_LOGIC_VECTOR(1 DOWNTO 0);  -- Selector del registro B.
            data_in   : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Puerto de entrada data_in.
            reg_a_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Salida del registro A.
            reg_b_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)  -- Salida del registro B.
        );  
    END COMPONENT;  

    COMPONENT ControlUnit IS 
        PORT (
            clk         : IN  STD_LOGIC;  -- Entrada de reloj.
            rst_n       : IN  STD_LOGIC;  -- Reset activo en bajo.
            ir_in       : IN  STD_LOGIC_VECTOR(7 downto 0);  -- Entrada de instruccion desde el IR.
            sw_in       : IN  STD_LOGIC_VECTOR(2 downto 0);  -- Entrada de switches fisicos.
            ram_data_in : IN  STD_LOGIC_VECTOR(7 downto 0);  -- Entrada de dato leido desde RAM.
            pc_inc      : OUT STD_LOGIC;  -- Control de incremento del PC.
            pc_load     : OUT STD_LOGIC;  -- Control de carga/salto del PC.
            pc_target   : OUT STD_LOGIC_VECTOR(7 downto 0);  -- Direccion destino para salto del PC.
            ir_load     : OUT STD_LOGIC;  -- Control de carga del IR.
            reg_we      : OUT STD_LOGIC;  -- Control de escritura en registros.
            reg_sel_a   : OUT STD_LOGIC_VECTOR(1 downto 0);  -- Selector A generado por la CU.
            reg_sel_b   : OUT STD_LOGIC_VECTOR(1 downto 0);  -- Selector B generado por la CU.
            cu_dato_alu : OUT STD_LOGIC_VECTOR(7 downto 0);  -- Dato enviado desde la CU hacia la ALU.
            alu_sel     : OUT STD_LOGIC_VECTOR(3 downto 0);  -- Operacion seleccionada para la ALU.
            ram_we      : OUT STD_LOGIC;  -- Habilitacion de escritura en RAM.
            ram_addr    : OUT STD_LOGIC_VECTOR(7 downto 0);  -- Direccion enviada a la RAM.
            salidas_en  : OUT STD_LOGIC;  -- Habilitacion para actualizar salidas fisicas.
            cu_out_led  : OUT STD_LOGIC;  -- Valor de LED generado por la CU.
            cu_out_vent : OUT STD_LOGIC  -- Valor de ventilador generado por la CU.
        );  
    END COMPONENT;  

    COMPONENT ALU IS  
        PORT (
            dato_in  : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dato de entrada desde la CU.
            reg_a_in : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Operando A desde el banco de registros.
            reg_b_in : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Operando B desde el banco de registros.
            ALU_Sel  : IN  STD_LOGIC_VECTOR(3 DOWNTO 0);  -- Selector de operacion de la ALU.
            res_led  : OUT STD_LOGIC;  -- Resultado de la ALU para LED.
            res_vent : OUT STD_LOGIC;  -- Resultado de la ALU para ventilador.
            Zero     : OUT STD_LOGIC  -- Bandera Zero de la ALU.
        );  
    END COMPONENT;  

    COMPONENT RAM IS  
        PORT (
            clk      : IN  STD_LOGIC;  -- Entrada del reloj principal.
            ram_we   : IN  STD_LOGIC;  -- Habilitacion de escritura en RAM.
            address  : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Direccion de lectura de la memoria.
            data_in  : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Puerto de entrada data_in.
            data_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)  -- Dato leido desde RAM.
        );  
    END COMPONENT;  


    -- A. ADDRESS PATH
    SIGNAL addr_pc_to_rom     : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Direccion del PC hacia la ROM.
    SIGNAL addr_pc_target     : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Direccion de salto desde la CU al PC.
    SIGNAL addr_cu_to_reg_a   : STD_LOGIC_VECTOR(1 DOWNTO 0);  -- Seleccion de registro A desde la CU.
    SIGNAL addr_cu_to_reg_b   : STD_LOGIC_VECTOR(1 DOWNTO 0);  -- Seleccion de registro B desde la CU.
    SIGNAL addr_cu_to_ram     : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Direccion enviada por la CU a la RAM.

    -- B. DATA PATH
    SIGNAL data_rom_to_ir     : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Instruccion leida de ROM hacia IR.
    SIGNAL data_ir_to_cu      : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Instruccion enviada del IR a la CU.
    SIGNAL data_sw_to_cu      : STD_LOGIC_VECTOR(2 DOWNTO 0);  -- Bus de switches hacia la CU.
    SIGNAL data_cu_to_alu     : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dato enviado de la CU a la ALU.
    SIGNAL data_alu_res_led   : STD_LOGIC;  -- Bit de resultado LED desde la ALU.
    SIGNAL data_alu_res_vent  : STD_LOGIC;  -- Bit de resultado ventilador desde la ALU.
    SIGNAL data_alu_out       : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Bus de resultado empaquetado de la ALU.
    SIGNAL data_reg_a_to_alu  : STD_LOGIC_VECTOR(7 DOWNTO 0); -- Va EXCLUSIVAMENTE a ALU.reg_a_in  -- Dato del registro A hacia la ALU.
    SIGNAL data_reg_b_to_alu  : STD_LOGIC_VECTOR(7 DOWNTO 0); -- Va EXCLUSIVAMENTE a ALU.reg_b_in  -- Dato del registro B hacia la ALU.
    SIGNAL data_ram_to_cu     : STD_LOGIC_VECTOR(7 DOWNTO 0); -- Ãšnico retorno hacia ControlUnit  -- Dato de retorno desde RAM hacia la CU.
    SIGNAL data_cu_out_led    : STD_LOGIC;  -- Valor de LED entregado por la CU.
    SIGNAL data_cu_out_vent   : STD_LOGIC;  -- Valor de ventilador entregado por la CU.

    -- C. CONTROL PATH Y DEMÃS SEÃ‘ALES
    SIGNAL clk_cpu            : STD_LOGIC;  -- Reloj dividido para la CPU.
    SIGNAL rst_div            : STD_LOGIC;  -- Reset adaptado para el divisor.
    SIGNAL ctrl_pc_inc        : STD_LOGIC;  -- Senal de control para incrementar PC.
    SIGNAL ctrl_pc_load       : STD_LOGIC;  -- Senal de control para cargar PC.
    SIGNAL ctrl_ir_load       : STD_LOGIC;  -- Senal de control para cargar IR.
    SIGNAL ctrl_reg_we        : STD_LOGIC;  -- Senal de control para escribir en registros.
    SIGNAL ctrl_alu_sel       : STD_LOGIC_VECTOR(3 DOWNTO 0);  -- Selector de operacion de la ALU.
    SIGNAL ctrl_alu_zero      : STD_LOGIC;  -- Bandera Zero proveniente de la ALU.
    SIGNAL ctrl_ram_we        : STD_LOGIC;  -- Senal de control para escritura en RAM.
    SIGNAL ctrl_salidas_en    : STD_LOGIC;  -- Habilitacion de actualizacion de salidas.
    SIGNAL r_luz              : STD_LOGIC := '0';  -- Registro interno de la salida de luz.
    SIGNAL r_vent             : STD_LOGIC := '0';  -- Registro interno de la salida de ventilador.

BEGIN  
    rst_div       <= NOT rst_n;  -- Adaptacion de reset para el divisor (activo en alto).
    data_sw_to_cu <= sw_vent & sw_luz & sw_modo;  -- Empaquetado de switches en un bus de 3 bits.
    data_alu_out  <= "00000" & data_alu_res_vent & data_alu_res_led & ctrl_alu_zero;  -- Empaquetado de resultados de la ALU en 8 bits.

    U_DIV : divisor_frecuencia  
        GENERIC MAP (
            FININ => F_CLK_HZ,  -- Asignacion del generico FININ.
            FOUT  => F_CPU_HZ  -- Asignacion del generico FOUT.
        )  
        PORT MAP (
            clk_in  => clk,  -- Conexion de la entrada de reloj.
            reset   => rst_div,  -- Conexion de reset.
            clk_out => clk_cpu  -- Conexion de la salida de reloj.
        );  

    U_PC : ProgramCounter  
        PORT MAP (
            clk     => clk_cpu,  -- Conexion del reloj.
            rst_n   => rst_n,  -- Conexion de reset activo en bajo.
            pc_inc  => ctrl_pc_inc,  -- Conexion de la senal de incremento del PC.
            pc_load => ctrl_pc_load,  -- Conexion de la senal de carga del PC.
            data_in => addr_pc_target,  -- Conexion de la entrada de datos.
            pc_out  => addr_pc_to_rom  -- Conexion de la salida de direccion del PC.
        );  

    U_ROM : ROM  
        PORT MAP (
            address  => addr_pc_to_rom,  -- Conexion de la direccion de memoria.
            data_out => data_rom_to_ir  -- Conexion de la salida de datos.
        );  

    U_IR : IR  
        PORT MAP (
            clk     => clk_cpu,  -- Conexion del reloj.
            rst_n   => rst_n,  -- Conexion de reset activo en bajo.
            ir_load => ctrl_ir_load,  -- Conexion de la senal de carga del IR.
            data_in => data_rom_to_ir,  -- Conexion de la entrada de datos.
            ir_out  => data_ir_to_cu  -- Conexion de la salida del IR.
        );  

    U_REGS : BancoRegistros  
        PORT MAP (
            clk       => clk_cpu,  -- Conexion del reloj.
            rst_n     => rst_n,  -- Conexion de reset activo en bajo.
            reg_we    => ctrl_reg_we,  -- Conexion de habilitacion de escritura en registros.
            sel_a     => addr_cu_to_reg_a,  -- Conexion del selector A.
            sel_b     => addr_cu_to_reg_b,  -- Conexion del selector B.
            data_in   => data_alu_out,  -- Conexion de la entrada de datos.
            reg_a_out => data_reg_a_to_alu,  -- Conexion de salida del registro A.
            reg_b_out => data_reg_b_to_alu  -- Conexion de salida del registro B.
        );  
		  
    U_CU : ControlUnit  
        PORT MAP (
            clk         => clk_cpu,  -- Conexion del reloj.
            rst_n       => rst_n,  -- Conexion de reset activo en bajo.
            ir_in       => data_ir_to_cu,  -- Conexion de la instruccion de entrada.
            sw_in       => data_sw_to_cu,  -- Conexion de entrada de switches.
            ram_data_in => data_ram_to_cu,  -- Conexion de dato leido desde RAM.
            pc_inc      => ctrl_pc_inc,  -- Conexion de la senal de incremento del PC.
            pc_load     => ctrl_pc_load,  -- Conexion de la senal de carga del PC.
            pc_target   => addr_pc_target,  -- Conexion de direccion de salto.
            ir_load     => ctrl_ir_load,  -- Conexion de la senal de carga del IR.
            reg_we      => ctrl_reg_we,  -- Conexion de habilitacion de escritura en registros.
            reg_sel_a   => addr_cu_to_reg_a,  -- Conexion del selector A de registros.
            reg_sel_b   => addr_cu_to_reg_b,  -- Conexion del selector B de registros.
            cu_dato_alu => data_cu_to_alu,  -- Conexion del dato de la CU hacia la ALU.
            alu_sel     => ctrl_alu_sel,  -- Conexion del selector de operacion de la ALU.
            ram_we      => ctrl_ram_we,  -- Conexion de habilitacion de escritura en RAM.
            ram_addr    => addr_cu_to_ram,  -- Conexion de direccion de RAM.
            salidas_en  => ctrl_salidas_en,  -- Conexion de habilitacion de salidas.
            cu_out_led  => data_cu_out_led,  -- Conexion del valor de LED desde la CU.
            cu_out_vent => data_cu_out_vent  -- Conexion del valor de ventilador desde la CU.
        );  

    U_ALU : ALU  
        PORT MAP (
            dato_in  => data_cu_to_alu,  -- Conexion del dato de entrada a la ALU.
            reg_a_in => data_reg_a_to_alu,  -- Conexion del operando A de la ALU.
            reg_b_in => data_reg_b_to_alu,  -- Conexion del operando B de la ALU.
            ALU_Sel  => ctrl_alu_sel,  -- Conexion del selector de operacion de la ALU.
            res_led  => data_alu_res_led,  -- Conexion del resultado de LED de la ALU.
            res_vent => data_alu_res_vent,  -- Conexion del resultado de ventilador de la ALU.
            Zero     => ctrl_alu_zero  -- Conexion de la bandera Zero.
        );  

    U_RAM : RAM  
        PORT MAP (
            clk      => clk_cpu,  -- Conexion del reloj.
            ram_we   => ctrl_ram_we,  -- Conexion de habilitacion de escritura en RAM.
            address  => addr_cu_to_ram,  -- Conexion de la direccion de memoria.
            data_in  => data_alu_out,  -- Conexion de la entrada de datos.
            data_out => data_ram_to_cu  -- Conexion de la salida de datos.
        );  

    -- Proceso secuencial para registrar las salidas fisicas.
    PROCESS (clk_cpu, rst_n)
    BEGIN  
        IF rst_n = '0' THEN
            r_luz  <= '0';  -- Limpieza del registro de luz.
            r_vent <= '0';  -- Limpieza del registro de ventilador.
        ELSIF rising_edge(clk_cpu) THEN
            -- Actualizacion solo cuando la CU habilita salidas.
            IF ctrl_salidas_en = '1' THEN
                r_luz  <= data_cu_out_led;  -- Carga del valor de luz desde la CU.
                r_vent <= data_cu_out_vent;  -- Carga del valor de ventilador desde la CU.
            END IF;  
        END IF;  
    END PROCESS;  

    out_luz  <= r_luz;  -- Conexion del registro interno al pin de salida de luz.
    out_vent <= r_vent;  -- Conexion del registro interno al pin de salida de ventilador.

END structural;  

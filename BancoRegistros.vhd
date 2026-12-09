LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;


ENTITY BancoRegistros IS
    PORT (
        clk : IN STD_LOGIC; -- Reloj del sistema
        rst_n : IN STD_LOGIC; -- Reset asíncrono (activo bajo)
        reg_we : IN STD_LOGIC; -- Habilitación de escritura
		  --reg_src : IN STD_LOGIC;
        sel_a : IN STD_LOGIC_VECTOR(1 DOWNTO 0); -- Selector Registro A (Fuente/Destino)
        sel_b : IN STD_LOGIC_VECTOR(1 DOWNTO 0); -- Selector Registro B (Fuente)
        data_in : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dato a escribir en Reg_A
		  --reg_sw_out : OUT STD_LOGIC_VECTOR(7 downto 0);
		  --reg_alu_out : OUT STD_LOGIC_VECTOR(7 downto 0);
		  --reg_addr_out : OUT STD_LOGIC_VECTOR(7 downto 0)
        reg_a_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0); -- Valor leído de Reg_A
        reg_b_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) -- Valor leído de Reg_B
    );
END BancoRegistros;


ARCHITECTURE behave OF BancoRegistros IS
    TYPE reg_file_type IS ARRAY (0 TO 3) OF STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL regs : reg_file_type;
BEGIN
    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            -- Valores precargados al hacer Reset para facilitar pruebas en simulación
            regs(0) <= x"00"; -- R0 = 0
            regs(1) <= x"00"; -- R1 = 1
            regs(2) <= x"00"; -- R2 = 12
            regs(3) <= x"00"; -- R3 = 14 (puntero base para RAM y JUMP)
        ELSIF rising_edge(clk) THEN
            IF reg_we = '1' THEN
                regs(TO_INTEGER(UNSIGNED(sel_a))) <= data_in;
            END IF;
        END IF;
    END PROCESS;


    -- Lectura asíncrona (combinacional) simultánea de ambos operandos
    reg_a_out <= regs(TO_INTEGER(UNSIGNED(sel_a)));
    reg_b_out <= regs(TO_INTEGER(UNSIGNED(sel_b)));
END behave;
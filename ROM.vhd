-- ============================================================================
-- MÓDULO: MemoriaPrograma.vhd
-- DESCRIPCIÓN: Memoria ROM de 16x8 bits (Arquitectura Harvard) con un programa
--              de prueba precargado para verificar operaciones de ALU, RAM y saltos.
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;


ENTITY MemoriaPrograma IS
    PORT (
        address : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dirección proveniente del PC
        data_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) -- Instrucción leída hacia el IR
    );
END MemoriaPrograma;


ARCHITECTURE behave OF MemoriaPrograma IS
    TYPE rom_array IS ARRAY (0 TO 15) OF STD_LOGIC_VECTOR(7 DOWNTO 0);


    -- Formato de instrucción: [ OpCode (4b) | Reg_A (2b) | Reg_B (2b) ]
    -- Registros al iniciar: R0=0, R1=5, R2=3, R3=0
    CONSTANT ROM_CONTENT : rom_array := (
        0  => "01100011", -- 0x16: ADD   R1, R2    -> R1 = R1 + R2 (5 + 3 = 8)
        1  => "00110001", -- 0x54: INC   R1        -> R1 = R1 + 1  (8 + 1 = 9)
        2  => "10010010", -- 0x77: STORE R1, [R3]  -> RAM[0] = 9   (usando R3=0)
		  
        3  => "01100001", -- 0x63: LOAD  R0, [R3]  -> R0 = RAM[0]  (R0 = 9)
        4  => "01010000", -- 0x22: SUB   R0, R2    -> R0 = R0 - R2 (9 - 3 = 6)
        5  => "01110001", -- 0x83: JUMP  [R3]      -> PC = R3 (Salta a dir 0x00)
		  6  => "00010000",
		  7  => "01011100",
		  8  => "01110011",
		  9  => "00101101",
		  10 => "00100000",
		  11 => "10000000",
		  
		  12 => "01100011",
		  13 => "01011100",
		  14 => "01110011",
		  15 => "00101101"
		  
        --OTHERS => "00000000" -- NOP
    );


    SIGNAL addr_int : INTEGER RANGE 0 TO 15;
BEGIN
    -- Se utilizan los 4 bits menos significativos para direccionar las 16 palabras
    addr_int <= TO_INTEGER(UNSIGNED(address(3 DOWNTO 0)));
    data_out <= ROM_CONTENT(addr_int);
END behave;
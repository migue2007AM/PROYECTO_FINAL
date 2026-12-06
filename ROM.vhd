-- ============================================================================
-- MÓDULO: ROM.vhd
-- DESCRIPCIÓN: Memoria ROM de 16x8 bits (Arquitectura Harvard) con un programa
--              de prueba precargado para verificar operaciones de ALU, RAM y saltos.
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;


ENTITY ROM IS
    PORT (
        address : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dirección proveniente del PC
        data_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) -- Instrucción leída hacia el IR
    );
END ROM;


ARCHITECTURE behave OF ROM IS
    TYPE rom_array IS ARRAY (0 TO 15) OF STD_LOGIC_VECTOR(7 DOWNTO 0);   -- Define una matriz de datos de 16 celdas con datos de 8 bits


    -- Se toma como constante lo que se almacena en la ROM ya que como es de solo lectura no puede ser afectada en la logica del codigo
	 -- Formato de instrucción: [ OpCode (4b) | Reg_A (2b) | Reg_B (2b) ]
    -- Valores iniciales en Reset: R0=0x00, R1=0x01, R2=0x0C (12), R3=0x0E (14)
    CONSTANT ROM_CONTENT : rom_array := (
        
		  -- BLOQUE 1: Se toma la deicision de si el sistema esta en modo automatico o manual	
		  0  => "01100011", -- 0x63: LOAD  R0 , [R3] -> Lee el estado actual de los switches desde la posicion 14 de la ROM
        1  => "00110001", -- 0x31: AND   R0, R1    -> Aisla el bit 0 del numero binario enviado ya que este es el que guarda el modo actual del sistema	
        2  => "10010010", -- 0x92: JZ    [R2]      -> Si sw_modo = 0, salta a la direccion 12 (manual), sino sigue a la direccion 3 (automatico)
		  
		  -- BLOQUE 2: Modo automatico
        3  => "01100001", -- 0x61: LOAD  R0, [R1]  -> R0 = RAM[0]  (R0 = 9)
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
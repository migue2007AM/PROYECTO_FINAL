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


    CONSTANT ROM_CONTENT : rom_array := (
        
		  -- BLOQUE 1: Se toma la deicision de si el sistema esta en modo automatico o manual	
		  0  => "01000100", -- Ctrl = '01' | ALU = "0001" (Identifica en modo esta el sistema), (como el tiempo aqui no se tiene en cuenta los dos ultimos bits menos significativos son '00')
		  
		  -- BLOQUE 2: Modo Manual
        1  => "10001000", -- Ctrl = '10' | ALU = "0010" ()
        2  => "00000000", -- Ctrl = '00' | ALU = "0000" (Regresa al PC)
		  
		  -- BLOQUE 2: Modo automatico
        3  => "11001101", -- Ctrl = '11' | ALU = "0011" (Enciende LEDs), ('01' 2s)
        4  => "11010000", -- Ctrl = '11' | ALU = "0100" (Apaga LEDs), ('00' 1s)
        5  => "11010101", -- Ctrl = '11' | ALU = "0101" (Enciende Ventilador), ('01' 2s)
		  6  => "11011000", -- Ctrl = '11' | ALU = "0110" (Apaga Ventilador), ('00' 1s)
		  7  => "11011110", -- Ctrl = '11' | ALU = "0111" (Ambos encendidos), ('10' 3s)
		  8  => "11010001", -- Ctrl = '11' | ALU = "0100" (LED se apaga y queda el Ventilador encendido), ('01' 2s)
		  9  => "11100001", -- Ctrl = '11' | ALU = "1000" (Todo apagado), ('01' 2s)
		  10 => "11011000", -- Ctrl = '11' | ALU = "0110" (Apaga Ventilador), ('00' 1s)
		  11 => "11001101", -- Ctrl = '11' | ALU = "0011" (Enciende LEDs), ('01' 2s)
		  12 => "11010000", -- Ctrl = '11' | ALU = "0100" (Apaga LEDs), ('00' 1s)
		  13 => "11010001", -- Ctrl = '11' | ALU = "0100" (LED se apaga y queda el Ventilador encendido), ('01' 2s)
		  14 => "11011110", -- Ctrl = '11' | ALU = "0111" (Ambos encendidos), ('10' 3s)
		  
		  
		  15 => "00000000",
		  --11 => "10000000",
		  
		  --12 => "01100011",
		  --13 => "01011100",
		  --14 => "01110011",
		  --15 => "00101101"
		  
        OTHERS => "00000000" -- NOP
    );


    SIGNAL addr_int : INTEGER RANGE 0 TO 15;
BEGIN
    -- Se utilizan los 4 bits menos significativos para direccionar las 16 palabras
    addr_int <= TO_INTEGER(UNSIGNED(address(3 DOWNTO 0)));
    data_out <= ROM_CONTENT(addr_int);
END behave;
-- ============================================================================
-- MÓDULO: RAM.vhd
-- DESCRIPCIÓN: Memoria RAM de datos de 16x8 bits con escritura síncrona
--              y lectura combinacional para instrucciones LOAD y STORE.
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;


ENTITY RAM IS
    PORT (
        clk      : IN STD_LOGIC; 							-- Reloj del sistema
        ram_we   : IN STD_LOGIC;  							-- Habilitación de escritura (STORE)
        address  : IN STD_LOGIC_VECTOR(7 DOWNTO 0);   -- Dirección de memoria
        data_in  : IN STD_LOGIC_VECTOR(7 DOWNTO 0);   -- Dato a escribir en RAM
        data_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)   -- Dato leído desde RAM
    );
END RAM;


ARCHITECTURE behave OF RAM IS
    TYPE ram_array IS ARRAY (0 TO 15) OF STD_LOGIC_VECTOR(7 DOWNTO 0);   -- Matriz compuesto por 16 filas que guardan datos de 8 bits
    SIGNAL RAM_CONTENT : ram_array := (OTHERS => (OTHERS => '0'));       -- Señal que declara la anterior matriz y además verifica que sus espacios inicien en 0
    SIGNAL addr_int : INTEGER RANGE 0 TO 15;										 -- Como los arreglos no se pueden anexar directamente como vector se transforma a tipo entero
BEGIN
    addr_int <= TO_INTEGER(UNSIGNED(address(3 DOWNTO 0)));   -- Toma los ultimos 4 valores de la direccion binaria de la memoria y los pasa a entero


	 -- Este process funciona con el reloj de salida del divisor de frecuencia del sistema (12 Hz en este caso), además de solo reacciona a flancos de subida donde solo guarda el dato a la RAM cuando se ha activado la bandera verde (ram_we = '1')
    PROCESS (clk)
    BEGIN
        IF rising_edge(clk) THEN
            IF ram_we = '1' THEN
                RAM_CONTENT(addr_int) <= data_in;
            END IF;
        END IF;
    END PROCESS;


    data_out <= RAM_CONTENT(addr_int);   -- Lectura del dato que se escribio en la RAM 
END behave;
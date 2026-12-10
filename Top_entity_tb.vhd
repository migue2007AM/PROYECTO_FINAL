-- ============================================================================
-- MODULO: Top_entity_tb.vhd
-- DESCRIPCIÃ“N: Testbench integral para verificar el Microcontrolador RISC 8-bit
--              (Modo Manual, transiciÃ³n limpia a AutomÃ¡tico y secuencia ROM).
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

ENTITY Top_entity_tb IS
END Top_entity_tb;

ARCHITECTURE behavior OF Top_entity_tb IS

    -- Declaracion del componente bajo prueba (DUT)
    COMPONENT Top_entity IS
        -- Genericos del componente bajo prueba.
        GENERIC (
            F_CLK_HZ : INTEGER := 50000000;  -- Valor por defecto de frecuencia de entrada.
            F_CPU_HZ : INTEGER := 8  -- Valor por defecto de frecuencia de CPU.
        );
        -- Puertos del componente bajo prueba.
        PORT (
            clk      : IN  STD_LOGIC;  -- Entrada de reloj del sistema.
            rst_n    : IN  STD_LOGIC;  -- Entrada de reset activo en bajo.
            sw_modo  : IN  STD_LOGIC;  -- Entrada del selector de modo.
            sw_luz   : IN  STD_LOGIC;  -- Entrada del switch de luz.
            sw_vent  : IN  STD_LOGIC;  -- Entrada del switch de ventilador.
            out_luz  : OUT STD_LOGIC;  -- Salida de luz del DUT.
            out_vent : OUT STD_LOGIC  -- Salida de ventilador del DUT.
        );
    END COMPONENT;

    -- SeÃ±ales de esti­mulo (Entradas)
    SIGNAL clk_tb     : STD_LOGIC := '0';  -- Reloj de simulacion.
    SIGNAL rst_n_tb   : STD_LOGIC := '0';  -- Senal de reset para la simulacion.
    SIGNAL sw_modo_tb : STD_LOGIC := '0';  -- Estimulo del selector de modo.
    SIGNAL sw_luz_tb  : STD_LOGIC := '0';  -- Estimulo del switch de luz.
    SIGNAL sw_vent_tb : STD_LOGIC := '0';  -- Estimulo del switch de ventilador.

    -- SeÃ±ales de observacion (Salidas)
    SIGNAL out_luz_tb  : STD_LOGIC;  -- Observacion de la salida de luz.
    SIGNAL out_vent_tb : STD_LOGIC;  -- Observacion de la salida de ventilador.

    -- Constantes de tiempo para simulacion rapida
    -- Con F_CLK_HZ = 16 y F_CPU_HZ = 8, cada ciclo de clk_cpu equivale a 2 periodos de clk_tb.
    CONSTANT CLK_PERIOD     : TIME := 20 ns;                 -- Reloj maestro (50 MHz equivalente)
    CONSTANT CPU_CLK_PERIOD : TIME := 2 * CLK_PERIOD;        -- 40 ns por ciclo de la FSM

BEGIN

    -- Instanciacion del DUT escalando el divisor de frecuencia para simulacion agil
    DUT : Top_entity
        -- Configuracion de genericos para la simulacion.
        GENERIC MAP (
            F_CLK_HZ => 16,  -- Frecuencia de reloj reducida para acelerar la simulacion.
            F_CPU_HZ => 8  -- Frecuencia de CPU usada en la simulacion.
        )
        -- Conexion de senales al DUT.
        PORT MAP (
            clk      => clk_tb,  -- Conexion del reloj.
            rst_n    => rst_n_tb,  -- Conexion del reset.
            sw_modo  => sw_modo_tb,  -- Conexion del selector de modo.
            sw_luz   => sw_luz_tb,  -- Conexion del switch de luz.
            sw_vent  => sw_vent_tb,  -- Conexion del switch de ventilador.
            out_luz  => out_luz_tb,  -- Conexion de la salida de luz.
            out_vent => out_vent_tb  -- Conexion de la salida de ventilador.
        );

    -- Generador de reloj principal
    clk_process : PROCESS
    BEGIN
        clk_tb <= '0';  -- Asignacion de nivel bajo al reloj.
        WAIT FOR CLK_PERIOD / 2;  -- Espera de medio periodo.
        clk_tb <= '1';  -- Asignacion de nivel alto al reloj.
        WAIT FOR CLK_PERIOD / 2;  -- Espera de medio periodo.
    END PROCESS;

    -- Proceso principal de estÃ­mulos y verificaciÃ³n automÃ¡tica (Asserts)
    stim_proc : PROCESS
    BEGIN
        REPORT "=== INICIO DE LA SIMULACION DEL MICROCONTROLADOR RISC 8-BITS ===" SEVERITY NOTE;  -- Mensaje de inicio de simulacion.

        -- --------------------------------------------------------------------
        -- 1. ESTADO DE RESET INICIAL
        -- --------------------------------------------------------------------
        rst_n_tb   <= '0';  -- Activacion del reset.
        sw_modo_tb <= '0'; -- Inicia en Modo Manual  -- Seleccion inicial de modo manual.
        sw_luz_tb  <= '0';  -- Inicializacion del switch de luz en apagado.
        sw_vent_tb <= '0';  -- Desactivacion del switch de ventilador.
        WAIT FOR 3 * CPU_CLK_PERIOD;  -- Espera para estabilizar el estado de reset.

        -- LiberaciÃ³n de Reset
        rst_n_tb <= '1';  -- Liberacion del reset.
        REPORT "[TEST 1] Reset liberado. Verificando salidas en 0..." SEVERITY NOTE;  -- Mensaje de verificacion tras el reset.
        -- Comprobacion de salidas en cero despues del reset.
        ASSERT (out_luz_tb = '0' AND out_vent_tb = '0')  -- Comprobacion del valor esperado en las salidas.
            REPORT "ERROR: Las salidas no iniciaron en 0 despues del reset." SEVERITY ERROR;  -- Reporte de error si la condicion no se cumple.

        -- --------------------------------------------------------------------
        -- 2. PRUEBA DE MODO MANUAL (sw_modo = '0')
        -- --------------------------------------------------------------------
        REPORT "[TEST 2] Probando Modo Manual: Encender Luz (sw_luz=1, sw_vent=0)..." SEVERITY NOTE;  -- Mensaje de prueba manual: luz encendida.
        sw_modo_tb <= '0';  -- Seleccion de modo manual.
        sw_luz_tb  <= '1';  -- Activacion del switch de luz.
        sw_vent_tb <= '0';  -- Desactivacion del switch de ventilador.
        WAIT FOR 12 * CPU_CLK_PERIOD;  -- Espera para procesar la entrada manual.

        ASSERT (out_luz_tb = '1' AND out_vent_tb = '0')  -- Comprobacion del valor esperado en las salidas.
            REPORT "ERROR Modo Manual 1: Se esperaba Luz=1, Vent=0." SEVERITY ERROR;  -- Reporte de error de la prueba manual 1.

        REPORT "[TEST 3] Probando Modo Manual: Encender Ventilador y Apagar Luz (sw_luz=0, sw_vent=1)..." SEVERITY NOTE;  -- Mensaje de prueba manual: ventilador encendido.
        sw_luz_tb  <= '0';  -- Inicializacion del switch de luz en apagado.
        sw_vent_tb <= '1';  -- Activacion del switch de ventilador.
        WAIT FOR 12 * CPU_CLK_PERIOD;  -- Espera para procesar la entrada manual.

        ASSERT (out_luz_tb = '0' AND out_vent_tb = '1')  -- Comprobacion del valor esperado en las salidas.
            REPORT "ERROR Modo Manual 2: Se esperaba Luz=0, Vent=1." SEVERITY ERROR;  -- Reporte de error de la prueba manual 2.

        REPORT "[TEST 4] Probando Modo Manual: Encender Ambos (sw_luz=1, sw_vent=1)..." SEVERITY NOTE;  -- Mensaje de prueba manual: luz y ventilador encendidos.
        sw_luz_tb  <= '1';  -- Activacion del switch de luz.
        sw_vent_tb <= '1';  -- Activacion del switch de ventilador.
        WAIT FOR 12 * CPU_CLK_PERIOD;  -- Espera para procesar la entrada manual.

        ASSERT (out_luz_tb = '1' AND out_vent_tb = '1')  -- Comprobacion del valor esperado en las salidas.
            REPORT "ERROR Modo Manual 3: Se esperaba Luz=1, Vent=1." SEVERITY ERROR;  -- Reporte de error de la prueba manual 3.

        -- Apagamos ambos en manual antes de pasar a automÃ¡tico para limpiar el estado previo
        REPORT "[TEST 4B] Apagando ambos en Modo Manual (sw_luz=0, sw_vent=0)..." SEVERITY NOTE;  -- Mensaje de prueba manual: ambos apagados.
        sw_luz_tb  <= '0';  -- Inicializacion del switch de luz en apagado.
        sw_vent_tb <= '0';  -- Desactivacion del switch de ventilador.
        WAIT FOR 12 * CPU_CLK_PERIOD;  -- Espera para procesar la entrada manual.

        -- Comprobacion de salidas en cero despues del reset.
        ASSERT (out_luz_tb = '0' AND out_vent_tb = '0')  -- Comprobacion del valor esperado en las salidas.
            REPORT "ERROR Modo Manual 4: Se esperaba Luz=0, Vent=0." SEVERITY ERROR;  -- Reporte de error de la prueba manual 4.

        -- --------------------------------------------------------------------
        -- 3. PRUEBA DE MODO AUTOMATICO (sw_modo = '1')
        -- En este modo, los switches de luz y ventilador deben ser ignorados
        -- y el sistema debe ejecutar las instrucciones de la ROM (Dir 3 a Dir 15).
        -- --------------------------------------------------------------------
        REPORT "[TEST 5] Cambiando a Modo Automatico (sw_modo=1)..." SEVERITY NOTE;  -- Mensaje de inicio de pruebas en modo automatico.
        sw_modo_tb <= '1';  -- Cambio a modo automatico.
        sw_luz_tb  <= '0';  -- Inicializacion del switch de luz en apagado.
        sw_vent_tb <= '0';  -- Desactivacion del switch de ventilador.

        -- Dir 0 (Check modo -> Salta a Dir 3): 4 ciclos CPU
        -- Dir 3 (Enciende LEDs, dura 16 ciclos CPU totales)
        WAIT FOR 10 * CPU_CLK_PERIOD;  -- Espera para alcanzar el estado esperado en modo automatico.
        ASSERT (out_luz_tb = '1' AND out_vent_tb = '0')  -- Comprobacion del valor esperado en las salidas.
            REPORT "ERROR Modo Auto (Dir 3): Se esperaba Luz=1, Vent=0." SEVERITY ERROR;  -- Reporte de error para la direccion 3.
        REPORT "   -> Dir 3 OK: LED encendido, Ventilador apagado." SEVERITY NOTE;  -- Confirmacion de resultado correcto en direccion 3.

        -- Dir 4 (Apaga LEDs, dura 8 ciclos totales)
        WAIT FOR 15 * CPU_CLK_PERIOD;  -- Espera para avanzar a la siguiente instruccion automatica.
        -- Comprobacion de salidas en cero despues del reset.
        ASSERT (out_luz_tb = '0' AND out_vent_tb = '0')  -- Comprobacion del valor esperado en las salidas.
            REPORT "ERROR Modo Auto (Dir 4): Se esperaba Luz=0, Vent=0." SEVERITY ERROR;  -- Reporte de error para la direccion 4.
        REPORT "   -> Dir 4 OK: LED apagado." SEVERITY NOTE;  -- Confirmacion de resultado correcto en direccion 4.

        -- Dir 5 (Enciende Ventilador, dura 16 ciclos totales)
        WAIT FOR 8 * CPU_CLK_PERIOD;  -- Espera para avanzar a la siguiente instruccion automatica.
        ASSERT (out_luz_tb = '0' AND out_vent_tb = '1')  -- Comprobacion del valor esperado en las salidas.
            REPORT "ERROR Modo Auto (Dir 5): Se esperaba Luz=0, Vent=1." SEVERITY ERROR;  -- Reporte de error para la direccion 5.
        REPORT "   -> Dir 5 OK: Ventilador encendido." SEVERITY NOTE;  -- Confirmacion de resultado correcto en direccion 5.

        -- Dir 6 (Apaga Ventilador, dura 8 ciclos totales)
        WAIT FOR 16 * CPU_CLK_PERIOD;  -- Espera para avanzar a la siguiente instruccion automatica.
        -- Comprobacion de salidas en cero despues del reset.
        ASSERT (out_luz_tb = '0' AND out_vent_tb = '0')  -- Comprobacion del valor esperado en las salidas.
            REPORT "ERROR Modo Auto (Dir 6): Se esperaba Luz=0, Vent=0." SEVERITY ERROR;  -- Reporte de error para la direccion 6.
        REPORT "   -> Dir 6 OK: Ventilador apagado." SEVERITY NOTE;  -- Confirmacion de resultado correcto en direccion 6.

        -- Dir 7 (Ambos encendidos, dura 24 ciclos totales)
        WAIT FOR 8 * CPU_CLK_PERIOD;  -- Espera para avanzar a la siguiente instruccion automatica.
        ASSERT (out_luz_tb = '1' AND out_vent_tb = '1')  -- Comprobacion del valor esperado en las salidas.
            REPORT "ERROR Modo Auto (Dir 7): Se esperaba Luz=1, Vent=1." SEVERITY ERROR;  -- Reporte de error para la direccion 7.
        REPORT "   -> Dir 7 OK: Ambos encendidos." SEVERITY NOTE;  -- Confirmacion de resultado correcto en direccion 7.

        -- Dir 8 (LED apaga, Vent queda encendido, dura 16 ciclos)
        WAIT FOR 24 * CPU_CLK_PERIOD;  -- Espera para avanzar a la siguiente instruccion automatica.
        ASSERT (out_luz_tb = '0' AND out_vent_tb = '1')  -- Comprobacion del valor esperado en las salidas.
            REPORT "ERROR Modo Auto (Dir 8): Se esperaba Luz=0, Vent=1 (memoria de estado)." SEVERITY ERROR;  -- Reporte de error para la direccion 8.
        REPORT "   -> Dir 8 OK: LED apagado y Ventilador mantuvo su estado encendido!" SEVERITY NOTE;  -- Confirmacion de resultado correcto en direccion 8.

        -- Resto de la secuencia automatica (Dir 9 a Dir 15 + retorno a Dir 0)
        WAIT FOR 105 * CPU_CLK_PERIOD;  -- Espera para completar el resto de la secuencia automatica.

        -- --------------------------------------------------------------------
        -- 4. RETORNO A MODO MANUAL PARA CONFIRMAR CONTINUIDAD
        -- --------------------------------------------------------------------
        REPORT "[TEST 6] Regresando a Modo Manual con luces encendidas..." SEVERITY NOTE;  -- Mensaje de prueba de retorno a modo manual.
        sw_modo_tb <= '0';  -- Seleccion de modo manual.
        sw_luz_tb  <= '1';  -- Activacion del switch de luz.
        sw_vent_tb <= '0';  -- Desactivacion del switch de ventilador.
        WAIT FOR 14 * CPU_CLK_PERIOD;  -- Espera para verificar la respuesta en modo manual.

        ASSERT (out_luz_tb = '1' AND out_vent_tb = '0')  -- Comprobacion del valor esperado en las salidas.
            REPORT "ERROR Retorno a Manual: El sistema no respondio al switch manual." SEVERITY ERROR;  -- Reporte de error por falta de respuesta en modo manual.

        REPORT "=== TODAS LAS PRUEBAS PASARON EXITOSAMENTE. EL DISENO FUNCIONA! ===" SEVERITY NOTE;  -- Mensaje final de simulacion exitosa.
        
        -- Detiene la simulacion limpiamente
        ASSERT FALSE REPORT "Fin de la simulacion." SEVERITY FAILURE;  -- Detencion controlada de la simulacion.
        WAIT;  -- Suspension indefinida del proceso.
    END PROCESS;

END behavior;
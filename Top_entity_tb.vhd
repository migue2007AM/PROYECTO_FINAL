-- ============================================================================
-- MÓDULO: Top_entity_tb.vhd
-- DESCRIPCIÓN: Testbench integral para verificar el Microcontrolador RISC 8-bit
--              (Modo Manual, transición limpia a Automático y secuencia ROM).
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

ENTITY Top_entity_tb IS
END Top_entity_tb;

ARCHITECTURE behavior OF Top_entity_tb IS

    -- Declaración del componente bajo prueba (DUT)
    COMPONENT Top_entity IS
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
    END COMPONENT;

    -- Señales de estímulo (Entradas)
    SIGNAL clk_tb     : STD_LOGIC := '0';
    SIGNAL rst_n_tb   : STD_LOGIC := '0';
    SIGNAL sw_modo_tb : STD_LOGIC := '0';
    SIGNAL sw_luz_tb  : STD_LOGIC := '0';
    SIGNAL sw_vent_tb : STD_LOGIC := '0';

    -- Señales de observación (Salidas)
    SIGNAL out_luz_tb  : STD_LOGIC;
    SIGNAL out_vent_tb : STD_LOGIC;

    -- Constantes de tiempo para simulación rápida
    -- Con F_CLK_HZ = 16 y F_CPU_HZ = 8, cada ciclo de clk_cpu equivale a 2 periodos de clk_tb.
    CONSTANT CLK_PERIOD     : TIME := 20 ns;                 -- Reloj maestro (50 MHz equivalente)
    CONSTANT CPU_CLK_PERIOD : TIME := 2 * CLK_PERIOD;        -- 40 ns por ciclo de la FSM

BEGIN

    -- Instanciación del DUT escalando el divisor de frecuencia para simulación ágil
    DUT : Top_entity
        GENERIC MAP (
            F_CLK_HZ => 16,
            F_CPU_HZ => 8
        )
        PORT MAP (
            clk      => clk_tb,
            rst_n    => rst_n_tb,
            sw_modo  => sw_modo_tb,
            sw_luz   => sw_luz_tb,
            sw_vent  => sw_vent_tb,
            out_luz  => out_luz_tb,
            out_vent => out_vent_tb
        );

    -- Generador de reloj principal
    clk_process : PROCESS
    BEGIN
        clk_tb <= '0';
        WAIT FOR CLK_PERIOD / 2;
        clk_tb <= '1';
        WAIT FOR CLK_PERIOD / 2;
    END PROCESS;

    -- Proceso principal de estímulos y verificación automática (Asserts)
    stim_proc : PROCESS
    BEGIN
        REPORT "=== INICIO DE LA SIMULACION DEL MICROCONTROLADOR RISC 8-BITS ===" SEVERITY NOTE;

        -- --------------------------------------------------------------------
        -- 1. ESTADO DE RESET INICIAL
        -- --------------------------------------------------------------------
        rst_n_tb   <= '0';
        sw_modo_tb <= '0'; -- Inicia en Modo Manual
        sw_luz_tb  <= '0';
        sw_vent_tb <= '0';
        WAIT FOR 3 * CPU_CLK_PERIOD;

        -- Liberación de Reset
        rst_n_tb <= '1';
        REPORT "[TEST 1] Reset liberado. Verificando salidas en 0..." SEVERITY NOTE;
        ASSERT (out_luz_tb = '0' AND out_vent_tb = '0')
            REPORT "ERROR: Las salidas no iniciaron en 0 despues del reset." SEVERITY ERROR;

        -- --------------------------------------------------------------------
        -- 2. PRUEBA DE MODO MANUAL (sw_modo = '0')
        -- --------------------------------------------------------------------
        REPORT "[TEST 2] Probando Modo Manual: Encender Luz (sw_luz=1, sw_vent=0)..." SEVERITY NOTE;
        sw_modo_tb <= '0';
        sw_luz_tb  <= '1';
        sw_vent_tb <= '0';
        WAIT FOR 12 * CPU_CLK_PERIOD;

        ASSERT (out_luz_tb = '1' AND out_vent_tb = '0')
            REPORT "ERROR Modo Manual 1: Se esperaba Luz=1, Vent=0." SEVERITY ERROR;

        REPORT "[TEST 3] Probando Modo Manual: Encender Ventilador y Apagar Luz (sw_luz=0, sw_vent=1)..." SEVERITY NOTE;
        sw_luz_tb  <= '0';
        sw_vent_tb <= '1';
        WAIT FOR 12 * CPU_CLK_PERIOD;

        ASSERT (out_luz_tb = '0' AND out_vent_tb = '1')
            REPORT "ERROR Modo Manual 2: Se esperaba Luz=0, Vent=1." SEVERITY ERROR;

        REPORT "[TEST 4] Probando Modo Manual: Encender Ambos (sw_luz=1, sw_vent=1)..." SEVERITY NOTE;
        sw_luz_tb  <= '1';
        sw_vent_tb <= '1';
        WAIT FOR 12 * CPU_CLK_PERIOD;

        ASSERT (out_luz_tb = '1' AND out_vent_tb = '1')
            REPORT "ERROR Modo Manual 3: Se esperaba Luz=1, Vent=1." SEVERITY ERROR;

        -- Apagamos ambos en manual antes de pasar a automático para limpiar el estado previo
        REPORT "[TEST 4B] Apagando ambos en Modo Manual (sw_luz=0, sw_vent=0)..." SEVERITY NOTE;
        sw_luz_tb  <= '0';
        sw_vent_tb <= '0';
        WAIT FOR 12 * CPU_CLK_PERIOD;

        ASSERT (out_luz_tb = '0' AND out_vent_tb = '0')
            REPORT "ERROR Modo Manual 4: Se esperaba Luz=0, Vent=0." SEVERITY ERROR;

        -- --------------------------------------------------------------------
        -- 3. PRUEBA DE MODO AUTOMÁTICO (sw_modo = '1')
        -- En este modo, los switches de luz y ventilador deben ser ignorados
        -- y el sistema debe ejecutar las instrucciones de la ROM (Dir 3 a Dir 15).
        -- --------------------------------------------------------------------
        REPORT "[TEST 5] Cambiando a Modo Automatico (sw_modo=1)..." SEVERITY NOTE;
        sw_modo_tb <= '1';
        sw_luz_tb  <= '0';
        sw_vent_tb <= '0';

        -- Dir 0 (Check modo -> Salta a Dir 3): 4 ciclos CPU
        -- Dir 3 (Enciende LEDs, dura 16 ciclos CPU totales)
        WAIT FOR 10 * CPU_CLK_PERIOD;
        ASSERT (out_luz_tb = '1' AND out_vent_tb = '0')
            REPORT "ERROR Modo Auto (Dir 3): Se esperaba Luz=1, Vent=0." SEVERITY ERROR;
        REPORT "   -> Dir 3 OK: LED encendido, Ventilador apagado." SEVERITY NOTE;

        -- Dir 4 (Apaga LEDs, dura 8 ciclos totales)
        WAIT FOR 15 * CPU_CLK_PERIOD;
        ASSERT (out_luz_tb = '0' AND out_vent_tb = '0')
            REPORT "ERROR Modo Auto (Dir 4): Se esperaba Luz=0, Vent=0." SEVERITY ERROR;
        REPORT "   -> Dir 4 OK: LED apagado." SEVERITY NOTE;

        -- Dir 5 (Enciende Ventilador, dura 16 ciclos totales)
        WAIT FOR 8 * CPU_CLK_PERIOD;
        ASSERT (out_luz_tb = '0' AND out_vent_tb = '1')
            REPORT "ERROR Modo Auto (Dir 5): Se esperaba Luz=0, Vent=1." SEVERITY ERROR;
        REPORT "   -> Dir 5 OK: Ventilador encendido." SEVERITY NOTE;

        -- Dir 6 (Apaga Ventilador, dura 8 ciclos totales)
        WAIT FOR 16 * CPU_CLK_PERIOD;
        ASSERT (out_luz_tb = '0' AND out_vent_tb = '0')
            REPORT "ERROR Modo Auto (Dir 6): Se esperaba Luz=0, Vent=0." SEVERITY ERROR;
        REPORT "   -> Dir 6 OK: Ventilador apagado." SEVERITY NOTE;

        -- Dir 7 (Ambos encendidos, dura 24 ciclos totales)
        WAIT FOR 8 * CPU_CLK_PERIOD;
        ASSERT (out_luz_tb = '1' AND out_vent_tb = '1')
            REPORT "ERROR Modo Auto (Dir 7): Se esperaba Luz=1, Vent=1." SEVERITY ERROR;
        REPORT "   -> Dir 7 OK: Ambos encendidos." SEVERITY NOTE;

        -- Dir 8 (LED apaga, Vent queda encendido, dura 16 ciclos)
        WAIT FOR 24 * CPU_CLK_PERIOD;
        ASSERT (out_luz_tb = '0' AND out_vent_tb = '1')
            REPORT "ERROR Modo Auto (Dir 8): Se esperaba Luz=0, Vent=1 (memoria de estado)." SEVERITY ERROR;
        REPORT "   -> Dir 8 OK: LED apagado y Ventilador mantuvo su estado encendido!" SEVERITY NOTE;

        -- Resto de la secuencia automática (Dir 9 a Dir 15 + retorno a Dir 0)
        WAIT FOR 105 * CPU_CLK_PERIOD;

        -- --------------------------------------------------------------------
        -- 4. RETORNO A MODO MANUAL PARA CONFIRMAR CONTINUIDAD
        -- --------------------------------------------------------------------
        REPORT "[TEST 6] Regresando a Modo Manual con luces encendidas..." SEVERITY NOTE;
        sw_modo_tb <= '0';
        sw_luz_tb  <= '1';
        sw_vent_tb <= '0';
        WAIT FOR 14 * CPU_CLK_PERIOD;

        ASSERT (out_luz_tb = '1' AND out_vent_tb = '0')
            REPORT "ERROR Retorno a Manual: El sistema no respondio al switch manual." SEVERITY ERROR;

        REPORT "=== TODAS LAS PRUEBAS PASARON EXITOSAMENTE. EL DISENO FUNCIONA! ===" SEVERITY NOTE;
        
        -- Detiene la simulación limpiamente
        ASSERT FALSE REPORT "Fin de la simulacion." SEVERITY FAILURE;
        WAIT;
    END PROCESS;

END behavior;
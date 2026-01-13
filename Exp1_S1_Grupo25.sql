-- CASO 1: PROGRAMA DE PESOS TODOSUMA
-- NOTA: Se debe cambiar el valor de B_NUMRUN para cada cliente

-- Clientes a evaluar:
-- 1) KAREN SOFIA PRADENAS MANDIOLA      :B_NUMRUN = 21242003
-- 2) SILVANA MARTINA VALENZUELA DUARTE  :B_NUMRUN = 22176845
-- 3) DENISSE ALICIA DIAZ MIRANDA        :B_NUMRUN = 18858542
-- 4) AMANDA ROMINA LIZANA MARAMBIO      :B_NUMRUN = 22558061
-- 5) LUIS CLAUDIO LUNA JORQUERA         :B_NUMRUN = 21300628

SET SERVEROUTPUT ON;

-- Definición de variables BIND 

-- Variable BIND para el RUT del cliente
VARIABLE B_NUMRUN NUMBER

-- Variables BIND para los tramos de montos (trabajadores independientes)
VARIABLE B_TRAMO1 NUMBER
VARIABLE B_TRAMO2 NUMBER

-- Variables BIND para los valores de pesos
VARIABLE B_PESOS_NORMAL NUMBER
VARIABLE B_PESOS_EXTRA1 NUMBER
VARIABLE B_PESOS_EXTRA2 NUMBER
VARIABLE B_PESOS_EXTRA3 NUMBER

-- Asignación de valores para las variables BIND

-- RUT del cliente a procesar 
EXEC :B_NUMRUN := 21242003

-- Tramos de montos 
EXEC :B_TRAMO1 := 1000000
EXEC :B_TRAMO2 := 3000000

-- Valores de pesos 
EXEC :B_PESOS_NORMAL := 1200
EXEC :B_PESOS_EXTRA1 := 100
EXEC :B_PESOS_EXTRA2 := 300
EXEC :B_PESOS_EXTRA3 := 550


-- Bloque PL/SQL 
DECLARE
    -- Variables para almacenar datos del cliente
    v_nro_cliente           CLIENTE.NRO_CLIENTE%TYPE;
    v_numrun                CLIENTE.NUMRUN%TYPE;
    v_dvrun                 CLIENTE.DVRUN%TYPE;
    v_nombre_cliente        VARCHAR2(100);
    v_cod_tipo_cliente      CLIENTE.COD_TIPO_CLIENTE%TYPE;
    v_nombre_tipo_cliente   TIPO_CLIENTE.NOMBRE_TIPO_CLIENTE%TYPE;
    
    -- Variables para cálculos
    v_monto_total_creditos  NUMBER(12) := 0;
    v_pesos_normales        NUMBER(10) := 0;
    v_pesos_extras          NUMBER(10) := 0;
    v_total_pesos           NUMBER(10) := 0;
    v_unidades_100mil       NUMBER(10) := 0;
    v_anio_anterior         NUMBER(4);
    v_run_formateado        VARCHAR2(15);

BEGIN
    -- Obtener año anterior 
    v_anio_anterior := EXTRACT(YEAR FROM SYSDATE) - 1;
    
    DBMS_OUTPUT.PUT_LINE('============================================================');
    DBMS_OUTPUT.PUT_LINE('PROGRAMA DE PESOS TODOSUMA');
    DBMS_OUTPUT.PUT_LINE('Año de créditos a procesar: ' || v_anio_anterior);
    DBMS_OUTPUT.PUT_LINE('============================================================');
    
    -- Obtener datos del cliente 
    SELECT  c.NRO_CLIENTE, c.NUMRUN, c.DVRUN,
            c.PNOMBRE || ' ' || NVL(c.SNOMBRE, '') || ' ' || c.APPATERNO || ' ' || NVL(c.APMATERNO, ''),
            c.COD_TIPO_CLIENTE, tc.NOMBRE_TIPO_CLIENTE
    INTO    v_nro_cliente, v_numrun, v_dvrun, v_nombre_cliente, v_cod_tipo_cliente, 
            v_nombre_tipo_cliente
    FROM    CLIENTE c
    JOIN    TIPO_CLIENTE tc ON c.COD_TIPO_CLIENTE = tc.COD_TIPO_CLIENTE
    WHERE   c.NUMRUN = :B_NUMRUN;  
    
    v_run_formateado := TO_CHAR(v_numrun, 'FM99G999G999') || '-' || v_dvrun;
    
    DBMS_OUTPUT.PUT_LINE('Cliente: ' || TRIM(v_nombre_cliente));
    DBMS_OUTPUT.PUT_LINE('RUN: ' || v_run_formateado);
    DBMS_OUTPUT.PUT_LINE('Tipo: ' || v_nombre_tipo_cliente);
    
    -- Calcular suma de montos de créditos del año anterior
    SELECT  NVL(SUM(MONTO_SOLICITADO), 0)
    INTO    v_monto_total_creditos
    FROM    CREDITO_CLIENTE
    WHERE   NRO_CLIENTE = v_nro_cliente
    AND     EXTRACT(YEAR FROM FECHA_OTORGA_CRED) = v_anio_anterior;
    
    DBMS_OUTPUT.PUT_LINE('Monto total créditos: $' || TO_CHAR(v_monto_total_creditos, 'FM999,999,999'));
    
    -- Verificar si tiene créditos
    IF v_monto_total_creditos > 0 THEN
    
        v_unidades_100mil := TRUNC(v_monto_total_creditos / 100000);
        
        v_pesos_normales := v_unidades_100mil * :B_PESOS_NORMAL;
        
        -- Calcular pesos extras si es trabajador independiente (cod = 2)
        IF v_cod_tipo_cliente = 2 THEN
        
            -- Estructura condicional para determinar tramo 
            IF v_monto_total_creditos < :B_TRAMO1 THEN
                -- Tramo 1: Menor a $1.000.000
                v_pesos_extras := v_unidades_100mil * :B_PESOS_EXTRA1;
                DBMS_OUTPUT.PUT_LINE('Tramo 1 aplicado: $' || :B_PESOS_EXTRA1 || ' extras por unidad');
                
            ELSIF v_monto_total_creditos <= :B_TRAMO2 THEN
                -- Tramo 2: $1.000.001 - $3.000.000
                v_pesos_extras := v_unidades_100mil * :B_PESOS_EXTRA2;
                DBMS_OUTPUT.PUT_LINE('Tramo 2 aplicado: $' || :B_PESOS_EXTRA2 || ' extras por unidad');
                
            ELSE
                -- Tramo 3: Más de $3.000.000
                v_pesos_extras := v_unidades_100mil * :B_PESOS_EXTRA3;
                DBMS_OUTPUT.PUT_LINE('Tramo 3 aplicado: $' || :B_PESOS_EXTRA3 || ' extras por unidad');
            END IF;
            
        ELSE
            v_pesos_extras := 0;
        END IF;
        
        -- Calcular total de pesos
        v_total_pesos := v_pesos_normales + v_pesos_extras;
        
        DBMS_OUTPUT.PUT_LINE('Pesos normales: $' || v_pesos_normales);
        DBMS_OUTPUT.PUT_LINE('Pesos extras: $' || v_pesos_extras);
        DBMS_OUTPUT.PUT_LINE('TOTAL PESOS: $' || v_total_pesos);
        
        -- Insertar en tabla CLIENTE_TODOSUMA
        INSERT INTO CLIENTE_TODOSUMA (
            NRO_CLIENTE, RUN_CLIENTE, NOMBRE_CLIENTE, TIPO_CLIENTE, MONTO_SOLIC_CREDITOS, MONTO_PESOS_TODOSUMA
        ) VALUES (
            v_nro_cliente, v_run_formateado, 
            TRIM(v_nombre_cliente),v_nombre_tipo_cliente, v_monto_total_creditos, v_total_pesos
        );
        
        COMMIT;
        DBMS_OUTPUT.PUT_LINE('>>> Registro exitoso <<<');
        
    ELSE
        DBMS_OUTPUT.PUT_LINE('Cliente sin créditos en ' || v_anio_anterior);
    END IF;
    
    DBMS_OUTPUT.PUT_LINE('============================================================');

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('ERROR: Cliente con RUT ' || :B_NUMRUN || ' no encontrado');
    WHEN DUP_VAL_ON_INDEX THEN
        DBMS_OUTPUT.PUT_LINE('ERROR: Cliente ya existe en CLIENTE_TODOSUMA');
        DBMS_OUTPUT.PUT_LINE('Ejecute: DELETE FROM CLIENTE_TODOSUMA WHERE NRO_CLIENTE = ' || v_nro_cliente);
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ERROR: ' || SQLERRM);
        ROLLBACK;
END;
/

-- Resultado
SELECT * FROM CLIENTE_TODOSUMA ORDER BY NRO_CLIENTE;

--DELETE FROM CLIENTE_TODOSUMA;
--COMMIT;/*








-- CASO 2: Postergación de cuotas de créditos

-- Clientes a evaluar:
-- 1) SEBASTIAN QUINTANA  :B_NRO_CLIENTE=5,  :B_NRO_SOLIC=2001, :B_CUOTAS=2
-- 2) KAREN PRADENAS      :B_NRO_CLIENTE=67, :B_NRO_SOLIC=3004, :B_CUOTAS=1
-- 3) JULIAN ARRIAGADA    :B_NRO_CLIENTE=13, :B_NRO_SOLIC=2004, :B_CUOTAS=1

SET SERVEROUTPUT ON;


-- Variable BIND para el número de cliente
VARIABLE B_NRO_CLIENTE NUMBER

-- Variable BIND para el número de solicitud de crédito
VARIABLE B_NRO_SOLIC NUMBER

-- Variable BIND para la cantidad de cuotas a postergar
VARIABLE B_CUOTAS NUMBER

-- Asignación valores variables(Cambiar para cada cliente)

EXEC :B_NRO_CLIENTE := 5
EXEC :B_NRO_SOLIC := 2001
EXEC :B_CUOTAS := 2



-- Bloque PL/SQL 
DECLARE
    -- Variables para datos del cliente
    v_nombre_cliente        VARCHAR2(100);
    
    -- Variables para datos del crédito
    v_cod_credito           CREDITO_CLIENTE.COD_CREDITO%TYPE;
    v_nombre_credito        CREDITO.NOMBRE_CREDITO%TYPE;
    
    -- Variables para la última cuota
    v_ultima_cuota          CUOTA_CREDITO_CLIENTE.NRO_CUOTA%TYPE;
    v_valor_ultima_cuota    CUOTA_CREDITO_CLIENTE.VALOR_CUOTA%TYPE;
    v_fecha_venc_ultima     CUOTA_CREDITO_CLIENTE.FECHA_VENC_CUOTA%TYPE;
    
    -- Variables para cálculos
    v_tasa_interes          NUMBER(5,4) := 0;
    v_valor_nueva_cuota     NUMBER(10);
    v_nueva_fecha_venc      DATE;
    v_nueva_nro_cuota       NUMBER(3);
    v_cant_creditos_anio    NUMBER(3) := 0;
    v_anio_anterior         NUMBER(4);
    v_contador              NUMBER(2) := 0;
    v_aplica_condonacion    BOOLEAN := FALSE;

BEGIN
    -- Obtener año anterior  
    v_anio_anterior := EXTRACT(YEAR FROM SYSDATE) - 1;
    
    DBMS_OUTPUT.PUT_LINE('============================================================');
    DBMS_OUTPUT.PUT_LINE('POSTERGACIÓN DE CUOTAS');
    DBMS_OUTPUT.PUT_LINE('Cliente: ' || :B_NRO_CLIENTE || ' | Crédito: ' || :B_NRO_SOLIC || ' | Cuotas: ' || :B_CUOTAS);
    DBMS_OUTPUT.PUT_LINE('============================================================');
    
    -- Obtener nombre del cliente 
    SELECT  PNOMBRE || ' ' || NVL(SNOMBRE, '') || ' ' || APPATERNO || ' ' || NVL(APMATERNO, '')
    INTO    v_nombre_cliente
    FROM    CLIENTE 
    WHERE   NRO_CLIENTE = :B_NRO_CLIENTE;
    
    DBMS_OUTPUT.PUT_LINE('Nombre: ' || TRIM(v_nombre_cliente));
    
    -- Obtener tipo de crédito  
    SELECT  cc.COD_CREDITO, c.NOMBRE_CREDITO
    INTO    v_cod_credito, v_nombre_credito
    FROM    CREDITO_CLIENTE cc 
    JOIN    CREDITO c ON cc.COD_CREDITO = c.COD_CREDITO
    WHERE   cc.NRO_SOLIC_CREDITO = :B_NRO_SOLIC;
    
    DBMS_OUTPUT.PUT_LINE('Tipo crédito: ' || v_nombre_credito);
    
    -- Obtener última cuota del crédito 
    SELECT  NRO_CUOTA, VALOR_CUOTA, FECHA_VENC_CUOTA
    INTO    v_ultima_cuota, v_valor_ultima_cuota, v_fecha_venc_ultima
    FROM    CUOTA_CREDITO_CLIENTE
    WHERE   NRO_SOLIC_CREDITO = :B_NRO_SOLIC
    AND     NRO_CUOTA = (SELECT MAX(NRO_CUOTA) 
                         FROM CUOTA_CREDITO_CLIENTE 
                         WHERE NRO_SOLIC_CREDITO = :B_NRO_SOLIC);
    
    DBMS_OUTPUT.PUT_LINE('Última cuota actual: ' || v_ultima_cuota);
    DBMS_OUTPUT.PUT_LINE('Valor: $' || v_valor_ultima_cuota);
    DBMS_OUTPUT.PUT_LINE('Fecha venc: ' || TO_CHAR(v_fecha_venc_ultima, 'DD/MM/YYYY'));
    
    -- Determinar tasa de interés según tipo de crédito usando IF-ELSIF
    IF v_cod_credito = 1 THEN
        -- Crédito Hipotecario
        IF :B_CUOTAS = 1 THEN
            v_tasa_interes := 0;        -- 1 cuota sin interés
            DBMS_OUTPUT.PUT_LINE('Hipotecario - 1 cuota: 0% interés');
        ELSIF :B_CUOTAS = 2 THEN
            v_tasa_interes := 0.005;    -- 2 cuotas con 0.5%
            DBMS_OUTPUT.PUT_LINE('Hipotecario - 2 cuotas: 0.5% interés');
        END IF;
    ELSIF v_cod_credito = 2 THEN
        -- Crédito de Consumo
        v_tasa_interes := 0.01;         -- 1% interés
        DBMS_OUTPUT.PUT_LINE('Consumo - 1 cuota: 1% interés');
    ELSIF v_cod_credito = 3 THEN
        -- Crédito Automotriz
        v_tasa_interes := 0.02;         -- 2% interés
        DBMS_OUTPUT.PUT_LINE('Automotriz - 1 cuota: 2% interés');
    END IF;
    
    -- Verificar si cliente tiene más de 1 crédito en año anterior para condonación
    SELECT  COUNT(*)
    INTO    v_cant_creditos_anio
    FROM    CREDITO_CLIENTE
    WHERE   NRO_CLIENTE = :B_NRO_CLIENTE
    AND     EXTRACT(YEAR FROM FECHA_OTORGA_CRED) = v_anio_anterior;
    
    DBMS_OUTPUT.PUT_LINE('Créditos en ' || v_anio_anterior || ': ' || v_cant_creditos_anio);
    
    -- Estructura condicional para determinar si aplica condonación
    IF v_cant_creditos_anio > 1 THEN
        v_aplica_condonacion := TRUE;
        DBMS_OUTPUT.PUT_LINE('*** APLICA CONDONACIÓN DE ÚLTIMA CUOTA ***');
    END IF;
    
    -- Generar nuevas cuotas  
    DBMS_OUTPUT.PUT_LINE('--- Generando nuevas cuotas ---');
    v_contador := 1;
    
    WHILE v_contador <= :B_CUOTAS LOOP
        -- Calcular número de nueva cuota  
        v_nueva_nro_cuota := v_ultima_cuota + v_contador;
        
        -- Calcular fecha de vencimiento  
        v_nueva_fecha_venc := ADD_MONTHS(v_fecha_venc_ultima, v_contador);
        
        -- Calcular valor con interés 
        v_valor_nueva_cuota := ROUND(v_valor_ultima_cuota * (1 + v_tasa_interes));
        
        DBMS_OUTPUT.PUT_LINE('Cuota ' || v_nueva_nro_cuota || ': ' || 
                             TO_CHAR(v_nueva_fecha_venc, 'DD/MM/YYYY') || ' - $' || v_valor_nueva_cuota);
        
        -- Insertar nueva cuota (campos de pago quedan NULL)
        INSERT INTO CUOTA_CREDITO_CLIENTE (
            NRO_SOLIC_CREDITO, NRO_CUOTA, FECHA_VENC_CUOTA, VALOR_CUOTA,FECHA_PAGO_CUOTA, MONTO_PAGADO, 
            SALDO_POR_PAGAR, COD_FORMA_PAGO
        ) VALUES (
            :B_NRO_SOLIC, v_nueva_nro_cuota, v_nueva_fecha_venc,v_valor_nueva_cuota, 
            NULL, NULL, NULL, NULL
        );
        
        v_contador := v_contador + 1;
    END LOOP;
    
    -- Aplicar condonación si corresponde
    IF v_aplica_condonacion THEN
        -- Marcar última cuota original como pagada
        UPDATE  CUOTA_CREDITO_CLIENTE
        SET     FECHA_PAGO_CUOTA = FECHA_VENC_CUOTA,  -- Fecha pago =  vencimiento
                MONTO_PAGADO = VALOR_CUOTA,            -- Monto pagado = valor cuota
                SALDO_POR_PAGAR = 0                    -- Saldo = 0
        WHERE   NRO_SOLIC_CREDITO = :B_NRO_SOLIC
        AND     NRO_CUOTA = v_ultima_cuota;
        
        DBMS_OUTPUT.PUT_LINE('>>> Cuota ' || v_ultima_cuota || ' CONDONADA <<<');
    END IF;
    
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('>>> PROCESO COMPLETADO <<<');
    DBMS_OUTPUT.PUT_LINE('============================================================');

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('ERROR: Cliente o crédito no encontrado');
    WHEN DUP_VAL_ON_INDEX THEN
        DBMS_OUTPUT.PUT_LINE('ERROR: Las cuotas ya existen. Ejecute nuevamente el script.');
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ERROR: ' || SQLERRM);
        ROLLBACK;
END;
/

-- Verificar resultados del crédito procesado
SELECT NRO_SOLIC_CREDITO, NRO_CUOTA, 
       TO_CHAR(FECHA_VENC_CUOTA, 'DD/MM/YYYY') AS FECHA_VENC,
       VALOR_CUOTA,
       TO_CHAR(FECHA_PAGO_CUOTA, 'DD/MM/YYYY') AS FECHA_PAGO,
       MONTO_PAGADO, SALDO_POR_PAGAR
FROM CUOTA_CREDITO_CLIENTE 
WHERE NRO_SOLIC_CREDITO = :B_NRO_SOLIC
ORDER BY NRO_CUOTA;
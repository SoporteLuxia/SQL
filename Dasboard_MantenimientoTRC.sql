SET SESSION group_concat_max_len = 1000000;
-- =====================================================
-- 1. Columnas Dinamicas Tabla levantamiento
-- =====================================================
SELECT GROUP_CONCAT( CONCAT( "SUM(CASE WHEN A.levantamiento_id = ", id, " THEN 1 ELSE 0 END) AS '", UPPER(nombre), "'" ) ORDER BY id SEPARATOR ", " )
INTO @columnas FROM levantamiento L WHERE EXISTS (
    SELECT 1
    FROM casos X
    WHERE X.levantamiento_id = L.id
      AND X.status_id = 3
      AND X.casos_duplicados IS NULL
);
-- =====================================================
-- 2. CONSTRUCCIÓN TABLA - CASOS EN SEGUIMIENTO
-- =====================================================
SET @sql_A = CONCAT(
"
SELECT IFNULL(UPPER(C.nombre), 'TOTAL') AS 'SECTOR CIUDAD', ", @columnas, ", COUNT(*) AS 'TOTAL'
FROM casos A LEFT JOIN status_caso B ON B.id = A.status_id
			 LEFT JOIN sector_ciudad C ON C.id = A.sector_ciudad_id
             LEFT JOIN tipo_falla D ON D.id = A.tipo_falla_id
             LEFT JOIN trabajo_realizado F ON F.id = A.trabajo_realizado_id
             LEFT JOIN levantamiento G ON G.id = A.levantamiento_id
             LEFT JOIN ( SELECT ac.caso_id, MAX(ac.createdAt) AS createdAt, ac.status_new_caso, ac.status_modificacion FROM acciones ac WHERE ac.status_new_caso IN (1,2,3,4,5,7) AND ac.status_modificacion != 1 GROUP BY ac.caso_id) acc ON acc.caso_id = A.id
			 LEFT JOIN tmp_distancias LL ON LL.id = A.id 
WHERE A.status_id = 3 AND 
	  A.casos_duplicados IS NULL 
      GROUP BY C.nombre WITH ROLLUP
"
);

-- =====================================================
-- 3. CONSTRUCCIÓN TABLA - SEGUIMIENTO SECTORES
-- =====================================================
SET @sql_B = CONCAT(
"
SELECT IFNULL(UPPER(C.nombre), 'TOTAL') AS 'SECTOR CIUDAD', ", @columnas, ", COUNT(*) AS 'TOTAL'
FROM casos A LEFT JOIN status_caso B ON B.id = A.status_id
			 LEFT JOIN sector_ciudad C ON C.id = A.sector_ciudad_id
             LEFT JOIN tipo_falla D ON D.id = A.tipo_falla_id
             LEFT JOIN trabajo_realizado F ON F.id = A.trabajo_realizado_id
             LEFT JOIN levantamiento G ON G.id = A.levantamiento_id
             LEFT JOIN ( SELECT ac.caso_id, MAX(ac.createdAt) AS createdAt, ac.status_new_caso, ac.status_modificacion FROM acciones ac WHERE ac.status_new_caso IN (1,2,3,4,5,7) AND ac.status_modificacion != 1 GROUP BY ac.caso_id) acc ON acc.caso_id = A.id
			 LEFT JOIN tmp_distancias LL ON LL.id = A.id 
WHERE A.status_id = 3 AND 
	  A.tipo_falla_id IN (194, 243, 242) AND
	  A.casos_duplicados IS NULL 
      GROUP BY C.nombre WITH ROLLUP
"
);
-- =====================================================
-- 4. EJECUCIÓN
-- =====================================================
PREPARE stmt FROM @sql_A;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
-- =====================================================
-- 5. EJECUCIÓN
-- =====================================================
PREPARE stmt FROM @sql_B;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
-- =====================================================
-- 5. DETALLE
-- =====================================================
SELECT 
	UPPER(G.nombre) AS 'PROCEDENCIA', 
    A.id AS 'FOLIO CAPT', 
    A.folio AS 'FOLIO MUNICIPAL', 
    MID(DATE_ADD(FROM_UNIXTIME(A.created_at), INTERVAL -6 HOUR), 1, 10) AS 'FECHA DE LA FALLA',
    UPPER(B.Nombre) AS 'ESTADO', 
    UPPER(D.Nombre) AS 'GRUPO TIPO DE FALLA',
    UPPER(A.colonia) AS 'COLONIA', 
    UPPER(A.direccion) AS 'DIRECCION', 
    UPPER(C.nombre) AS 'SECTOR CIUDAD', 
    UPPER(F.nombre) AS 'TRABAJO REALIZADO'
FROM casos A LEFT JOIN status_caso B ON B.id = A.status_id 
             LEFT JOIN sector_ciudad C ON C.id = A.sector_ciudad_id 
             LEFT JOIN tipo_falla D ON D.id = A.tipo_falla_id 
             LEFT JOIN trabajo_realizado F ON F.id = A.trabajo_realizado_id 
             LEFT JOIN levantamiento G ON G.id = A.levantamiento_id 
             LEFT JOIN (SELECT ac.caso_id, MAX(ac.createdAt) AS 'createdAt', ac.status_new_caso, ac.status_modificacion FROM acciones ac WHERE ac.status_new_caso IN (1,2,3,4,5,7 ) AND ac.status_modificacion != 1 GROUP BY ac.caso_id ) acc ON acc.caso_id = A.id 
WHERE A.status_id = 3 AND
      A.casos_duplicados IS NULL;
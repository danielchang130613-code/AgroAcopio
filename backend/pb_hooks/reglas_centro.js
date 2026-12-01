/**
 * ============================================================================
 * MÓDULO AUXILIAR DE REGLAS Y CÁLCULOS DEL CENTRO — AGROACOPIO
 * Archivo: backend\pb_hooks\reglas_centro.js
 * ============================================================================
 *
 * EXPLICACIÓN PARA PROGRAMADORES JAVA:
 * - Piensa en este archivo como una clase de servicio utilitaria en Java
 *   (por ejemplo "public final class ReglasCentroService"), con métodos puros
 *   y consultas transaccionales reutilizadas por los controladores/interceptores.
 * - En PocketBase, los archivos ".pb.js" ejecutan cada petición HTTP en una
 *   máquina virtual aislada (pool de hilos/VMs). Por eso, las funciones
 *   compartidas se exportan con "module.exports = { ... }" en un archivo ".js"
 *   normal y se importan con "require(`${__hooks}/reglas_centro.js`)" (equivalente
 *   al "import" de un paquete en Java).
 */

/**
 * Redondea un número decimal a 2 cifras decimales exactas.
 * Equivalente en Java a BigDecimal.setScale(2, RoundingMode.HALF_UP).
 */
function redondear2(valor) {
  const n = Number(valor || 0);
  if (!Number.isFinite(n)) return 0;
  return Math.round((n + Number.EPSILON) * 100) / 100;
}

/**
 * Devuelve el factor de pago según la calidad del lote:
 *   A = 100 % (1.00)
 *   B =  70 % (0.70)
 *   C =  40 % (0.40)
 */
function factorCalidad(calidad) {
  if (calidad === "A") return 1.0;
  if (calidad === "B") return 0.7;
  if (calidad === "C") return 0.4;
  return 0;
}

/**
 * Calcula el peso neto de un lote:
 *   pesoNeto = pesoBruto - pesoRecipiente
 * NO se guarda en la base de datos; siempre se calcula.
 */
function calcularPesoNeto(pesoBruto, pesoRecipiente) {
  return redondear2(Number(pesoBruto || 0) - Number(pesoRecipiente || 0));
}

/**
 * Calcula el valor económico acreditado de un lote aceptado:
 *   valor = pesoNeto * precioKilo * factorCalidad
 * NO se guarda en la base de datos; siempre se calcula.
 */
function calcularValorLote(pesoBruto, pesoRecipiente, precioKilo, calidad) {
  const pesoNeto = calcularPesoNeto(pesoBruto, pesoRecipiente);
  const factor = factorCalidad(calidad);
  if (pesoNeto <= 0 || factor <= 0 || Number(precioKilo || 0) <= 0) {
    return 0;
  }
  return redondear2(pesoNeto * Number(precioKilo) * factor);
}

/**
 * Obtiene la fecha calendario local del servidor en formato ISO "YYYY-MM-DD".
 * Equivalente en Java a LocalDate.now().toString().
 */
function obtenerHoyLocalISO() {
  const ahora = new Date();
  const anio = ahora.getFullYear();
  const mes = String(ahora.getMonth() + 1).padStart(2, "0");
  const dia = String(ahora.getDate()).padStart(2, "0");
  return `${anio}-${mes}-${dia}`;
}

/**
 * Extrae los primeros 10 caracteres "YYYY-MM-DD" de cualquier cadena de fecha
 * de PocketBase (por ejemplo "2026-11-29 12:00:00.000Z" -> "2026-11-29").
 */
function extraerFechaISO(cadenaFecha) {
  if (!cadenaFecha) return "";
  const limpia = String(cadenaFecha).trim();
  const coincidencia = limpia.match(/^(\d{4}-\d{2}-\d{2})/);
  return coincidencia ? coincidencia[1] : "";
}

/**
 * Suma un número entero de días calendario a una fecha "YYYY-MM-DD".
 * Equivalente en Java a LocalDate.parse(fechaISO).plusDays(dias).toString().
 */
function sumarDiasISO(fechaISO, dias) {
  const base = extraerFechaISO(fechaISO);
  if (!base) return "";
  const partes = base.split("-");
  const anio = parseInt(partes[0], 10);
  const mes = parseInt(partes[1], 10) - 1;
  const dia = parseInt(partes[2], 10);
  const utc = new Date(Date.UTC(anio, mes, dia + Number(dias || 0)));
  const y = utc.getUTCFullYear();
  const m = String(utc.getUTCMonth() + 1).padStart(2, "0");
  const d = String(utc.getUTCDate()).padStart(2, "0");
  return `${y}-${m}-${d}`;
}

/**
 * Convierte un instante guardado por PocketBase (siempre en UTC, por ejemplo
 * "2026-11-29 23:30:00.000Z") a la fecha calendario LOCAL del servidor.
 *
 * ¿POR QUÉ? (Explicación para programadores Java):
 * PocketBase guarda las fechas en UTC. En Bolivia (UTC-4) un lote recibido a
 * las 21:00 hora local queda guardado como "01:00Z del día siguiente". Si
 * tomáramos los 10 primeros caracteres, el lote vencería un día más tarde.
 * Equivalente en Java a:
 *   Instant.parse(...).atZone(ZoneId.systemDefault()).toLocalDate()
 */
function fechaLocalISO(cadenaFecha) {
  const limpia = String(cadenaFecha || "").trim();
  if (!limpia) return "";
  const dt = new Date(limpia.replace(" ", "T"));
  if (isNaN(dt.getTime())) return extraerFechaISO(limpia);
  const y = dt.getFullYear();
  const m = String(dt.getMonth() + 1).padStart(2, "0");
  const d = String(dt.getDate()).padStart(2, "0");
  return `${y}-${m}-${d}`;
}

/**
 * Diferencia en días calendario entre dos fechas "YYYY-MM-DD" (destino - origen).
 * Equivalente en Java a ChronoUnit.DAYS.between(origen, destino).
 */
function diferenciaDiasISO(origenISO, destinoISO) {
  const a = extraerFechaISO(origenISO).split("-").map(Number);
  const b = extraerFechaISO(destinoISO).split("-").map(Number);
  if (a.length !== 3 || b.length !== 3) return 0;
  const utcA = Date.UTC(a[0], a[1] - 1, a[2]);
  const utcB = Date.UTC(b[0], b[1] - 1, b[2]);
  return Math.round((utcB - utcA) / 86400000);
}

/**
 * Calcula la fecha de vencimiento ("YYYY-MM-DD") de un lote recibido:
 *   vencimiento = fecha LOCAL de recepción + vidaUtilDias
 * NO se guarda en la base de datos; siempre se calcula.
 */
function calcularFechaVencimientoISO(fechaRecepcion, vidaUtilDias) {
  const base = fechaLocalISO(fechaRecepcion);
  if (!base) return "";
  return sumarDiasISO(base, Number(vidaUtilDias || 0));
}

/**
 * Adquiere un bloqueo de escritura inmediato en SQLite dentro de la transacción
 * actual (txApp) tocando una fila existente.
 *
 * ¿POR QUÉ ES CRÍTICO ESTO? (Explicación para programadores Java):
 * En SQLite (modo WAL), una transacción no bloquea a otras escrituras hasta
 * que ejecuta su primera sentencia UPDATE/INSERT. Si dos peticiones llegan
 * exactamente en el mismo milisegundo (como pide el punto 6 del examen para
 * despachos simultáneos y pagos simultáneos), este UPDATE serializa la segunda
 * petición igual que un bloque "synchronized" o "SELECT ... FOR UPDATE" en Java,
 * garantizando que la segunda lea los datos ya confirmados por la primera.
 */
function adquirirBloqueoColeccion(txApp, nombreColeccion) {
  txApp
    .db()
    .newQuery(
      "UPDATE _collections SET updated = updated WHERE name = {:nombre}"
    )
    .bind({ nombre: nombreColeccion })
    .execute();
}

function adquirirBloqueoRegistro(txApp, tabla, idRegistro) {
  txApp
    .db()
    .newQuery(`UPDATE ${tabla} SET updated = updated WHERE id = {:id}`)
    .bind({ id: idRegistro })
    .execute();
}

/**
 * Genera de forma secuencial, única y atómica el siguiente código de servidor:
 *   - Para productores: PROD-0001, PROD-0002, ...
 *   - Para lotes:       LOTE-0001, LOTE-0002, ...
 *
 * Versión robusta: además de buscar el máximo, verifica explícitamente que el
 * código generado no exista ya (por si hay registros con código vacío o
 * duplicados por errores anteriores). Si existe, incrementa hasta encontrar
 * uno libre.
 */
function generarSiguienteCodigo(txApp, nombreColeccion, prefijo) {
  adquirirBloqueoColeccion(txApp, nombreColeccion);

  const registros = txApp.findAllRecords(nombreColeccion);
  let maximo = 0;
  const patron = new RegExp(`^${prefijo}-(\\d+)$`);

  for (const reg of registros) {
    const cod = (reg.getString("codigo") || "").trim();
    const m = cod.match(patron);
    if (m) {
      const num = parseInt(m[1], 10);
      if (num > maximo) {
        maximo = num;
      }
    }
  }

  // Ahora buscamos el primer número libre a partir de maximo + 1,
  // verificando contra la base de datos que no exista ya.
  let siguiente = maximo + 1;
  let intentos = 0;
  while (intentos < 1000) {
    const candidato = `${prefijo}-${String(siguiente).padStart(4, "0")}`;
    const existentes = txApp.findRecordsByFilter(
      nombreColeccion,
      "codigo = {:cod}",
      "",
      1,
      0,
      { cod: candidato }
    );
    if (existentes.length === 0) {
      return candidato;
    }
    siguiente++;
    intentos++;
  }

  // Si llegamos aquí, hay un problema grave: lanzamos error claro
  throw new Error(
    `No se pudo generar un código único para ${nombreColeccion} después de 1000 intentos.`
  );
}

/**
 * Escribe un registro en la colección "eventos" desde el propio servidor.
 * Nadie puede invocar esto directamente por API porque createRule = null.
 */
function registrarEventoServidor(txApp, loteId, etapaDe, etapaA, fechaDt) {
  const colEventos = txApp.findCollectionByNameOrId("eventos");
  const evento = new Record(colEventos);
  evento.set("lote", loteId);
  evento.set("de", etapaDe || "");
  evento.set("a", etapaA);
evento.set("fecha", fechaDt || new Date());
  txApp.save(evento);
}

/**
 * Calcula la existencia actual disponible (en kg) de un lote:
 *   existencia = pesoNeto - suma(despachos.cantidad)
 * NO se guarda en la base de datos; siempre se calcula.
 */
function calcularExistenciaLote(txApp, loteRecord) {
  if (loteRecord.getString("estado") !== "aceptado") {
    return 0;
  }
  const pesoNeto = calcularPesoNeto(
    loteRecord.getFloat("pesoBruto"),
    loteRecord.getFloat("pesoRecipiente")
  );
  const despachos = txApp.findRecordsByFilter(
    "despachos",
    "lote = {:loteId}",
    "",
    0,
    0,
    { loteId: loteRecord.id }
  );
  let totalDespachado = 0;
  for (const d of despachos) {
    totalDespachado += d.getFloat("cantidad");
  }
  return redondear2(pesoNeto - totalDespachado);
}

/**
 * Calcula el estado de cuenta completo de un productor:
 *   acreditado = suma del valor de sus lotes aceptados
 *   pagado     = suma de sus pagos registrados
 *   saldo      = acreditado - pagado
 * NO se guarda en la base de datos; siempre se calcula.
 */
function calcularCuentaProductor(txApp, productorId) {
  const lotesAceptados = txApp.findRecordsByFilter(
    "lotes",
    "productor = {:prodId} && estado = 'aceptado'",
    "",
    0,
    0,
    { prodId: productorId }
  );

  let acreditado = 0;
  for (const lote of lotesAceptados) {
    acreditado += calcularValorLote(
      lote.getFloat("pesoBruto"),
      lote.getFloat("pesoRecipiente"),
      lote.getFloat("precioKilo"),
      lote.getString("calidad")
    );
  }
  acreditado = redondear2(acreditado);

  const pagos = txApp.findRecordsByFilter(
    "pagos",
    "productor = {:prodId}",
    "",
    0,
    0,
    { prodId: productorId }
  );

  let pagado = 0;
  for (const p of pagos) {
    pagado += p.getFloat("monto");
  }
  pagado = redondear2(pagado);

  const saldo = redondear2(acreditado - pagado);
  return { acreditado, pagado, saldo };
}

/**
 * ============================================================================
 * DATOS DE PRUEBA SIEMPRE "DESDE HOY" (Sección 10 del enunciado)
 * ============================================================================
 * La carpeta pb_data\ se entrega con los datos de prueba YA cargados. Como la
 * semilla calculó sus fechas el día en que se generó data.db, al abrir el
 * proyecto días después los lotes "por vencer" aparecerían vencidos y los
 * anuncios tendrían fechas pasadas.
 *
 * Esta función se ejecuta cada vez que arranca "pocketbase.exe serve":
 *   1. Comprueba que los datos de prueba sigan INTACTOS (mismas cantidades de
 *      registros y cada lote en la etapa original de la semilla).
 *   2. Si están intactos y fueron generados otro día, desplaza TODAS sus fechas
 *      (lotes, eventos, despachos y pagos) los mismos N días, de modo que la
 *      historia relativa (hace 5 días, mañana, etc.) vuelva a ser desde hoy.
 *   3. Si alguien ya trabajó con el sistema (creó, avanzó, pagó o despachó),
 *      NO toca nada: a partir de ese momento los datos son reales.
 * Equivalente en Java a un ApplicationRunner de Spring que ajusta un fixture.
 */
const ETAPAS_SEMILLA = {
  "LOTE-0001": "aceptado",
  "LOTE-0002": "aceptado",
  "LOTE-0003": "aceptado",
  "LOTE-0004": "aceptado",
  "LOTE-0005": "aceptado",
  "LOTE-0006": "aceptado",
  "LOTE-0007": "en_control",
  "LOTE-0008": "recibido",
  "LOTE-0009": "anunciado",
  "LOTE-0010": "anunciado",
  "LOTE-0011": "rechazado",
  "LOTE-0012": "cancelado",
};

function semillaIntacta(app) {
  if (
    app.countRecords("productores") !== 6 ||
    app.countRecords("lotes") !== 12 ||
    app.countRecords("despachos") !== 5 ||
    app.countRecords("pagos") !== 4 ||
    app.countRecords("eventos") !== 37
  ) {
    return false;
  }
  const lotes = app.findAllRecords("lotes");
  for (const lote of lotes) {
    if (ETAPAS_SEMILLA[lote.getString("codigo")] !== lote.getString("estado")) {
      return false;
    }
  }
  return true;
}

function rebasarFechasSemillaSiIntacta(app) {
  if (!semillaIntacta(app)) return;

  // LOTE-0004 se recibió "hoy" (día 0) cuando se generó la semilla
  const referencia = app.findFirstRecordByData("lotes", "codigo", "LOTE-0004");
  const diaSemilla = extraerFechaISO(referencia.getString("fechaRecepcion"));
  const delta = diferenciaDiasISO(diaSemilla, obtenerHoyLocalISO());
  if (!delta) return;

  const modificador = `${delta > 0 ? "+" : ""}${delta} days`;
  // CASE: los campos vacíos (lotes aún no recibidos) se dejan vacíos
  const desplazar = (col) =>
    `${col} = CASE WHEN ${col} IS NULL OR ${col} = '' THEN ${col} ` +
    `ELSE strftime('%Y-%m-%d %H:%M:%S.000Z', ${col}, {:mod}) END`;

  app.runInTransaction((txApp) => {
    const ejecutar = (sql) =>
      txApp.db().newQuery(sql).bind({ mod: modificador }).execute();
    ejecutar(`UPDATE lotes SET ${desplazar("fechaPrevista")}, ${desplazar("fechaRecepcion")}`);
    ejecutar(`UPDATE eventos SET ${desplazar("fecha")}`);
    ejecutar(`UPDATE despachos SET ${desplazar("fecha")}`);
    ejecutar(`UPDATE pagos SET ${desplazar("fecha")}`);
  });

  console.log(
    `[AgroAcopio] Datos de prueba intactos: fechas desplazadas ${modificador} para que sean relativas a hoy (${obtenerHoyLocalISO()}).`
  );
}

module.exports = {
  redondear2,
  factorCalidad,
  calcularPesoNeto,
  calcularValorLote,
  obtenerHoyLocalISO,
  extraerFechaISO,
  fechaLocalISO,
  diferenciaDiasISO,
  rebasarFechasSemillaSiIntacta,
  sumarDiasISO,
  calcularFechaVencimientoISO,
  adquirirBloqueoColeccion,
  adquirirBloqueoRegistro,
  generarSiguienteCodigo,
  registrarEventoServidor,
  calcularExistenciaLote,
  calcularCuentaProductor,
};

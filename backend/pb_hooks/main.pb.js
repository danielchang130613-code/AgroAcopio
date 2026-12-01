/// <reference path="../pb_data/types.d.ts" />

/**
 * ============================================================================
 * GARANTÍAS DEL SERVIDOR Y REGLAS DE NEGOCIO — AGROACOPIO
 * Archivo: backend\pb_hooks\main.pb.js
 * ============================================================================
 */

// ============================================================================
// 0. ARRANQUE: datos de prueba siempre relativos a la fecha de hoy
// ============================================================================
onBootstrap((e) => {
  // 1. Primero, deja que PocketBase termine de inicializarse.
  e.next();

  // 2. Ahora que la base de datos ya está lista, puedes usarla con seguridad.
  try {
    const reglas = require(`${__hooks}/reglas_centro.js`);
    reglas.rebasarFechasSemillaSiIntacta(e.app);
  } catch (err) {
    console.log(`[AgroAcopio] No se pudieron ajustar las fechas de prueba: ${err}`);
  }
});

// ============================================================================
// 1. PRODUCTORES
// ============================================================================

onRecordCreateRequest((e) => {
  const reglas = require(`${__hooks}/reglas_centro.js`);

  e.app.runInTransaction((txApp) => {
    e.app = txApp;

    const loteId = e.record.getString("lote");
    const cantidad = e.record.getFloat("cantidad");

    if (cantidad <= 0) {
      throw new BadRequestError("La cantidad a despachar debe ser mayor que cero.");
    }

    const lote = txApp.findRecordById("lotes", loteId);
    if (lote.getString("estado") !== "aceptado") {
      throw new BadRequestError("Solo se pueden despachar lotes aceptados.");
    }

    const producto = txApp.findRecordById("productos", lote.getString("producto"));
    const fechaRecepcion = lote.getString("fechaRecepcion");
    const vencimiento = reglas.calcularFechaVencimientoISO(fechaRecepcion, producto.getInt("vidaUtilDias"));
    const hoy = reglas.obtenerHoyLocalISO();
    if (vencimiento < hoy) {
      throw new BadRequestError("El lote está vencido y no puede despacharse.");
    }

    const existencia = reglas.calcularExistenciaLote(txApp, lote);
    if (cantidad > existencia) {
      throw new BadRequestError(`No hay suficiente existencia. Disponible: ${existencia.toFixed(2)} kg.`);
    }

    // Verificar FIFO
    const lotesMismoProducto = txApp.findRecordsByFilter(
      "lotes",
      "producto = {:prod} && estado = 'aceptado'",
      "fechaRecepcion",
      0,
      0,
      { prod: lote.getString("producto") }
    );

    const lotesConExistencia = lotesMismoProducto.filter((l) => {
      const venc = reglas.calcularFechaVencimientoISO(
        l.getString("fechaRecepcion"),
        producto.getInt("vidaUtilDias")
      );
      return venc >= hoy && reglas.calcularExistenciaLote(txApp, l) > 0;
    });

    lotesConExistencia.sort((a, b) => {
      const vencA = reglas.calcularFechaVencimientoISO(a.getString("fechaRecepcion"), producto.getInt("vidaUtilDias"));
      const vencB = reglas.calcularFechaVencimientoISO(b.getString("fechaRecepcion"), producto.getInt("vidaUtilDias"));
      return vencA.localeCompare(vencB);
    });

    if (lotesConExistencia.length > 0 && lotesConExistencia[0].id !== loteId) {
      throw new BadRequestError("Debe despacharse primero el lote que vence antes (FIFO).");
    }

    // ⚠️ ASIGNACIÓN DE LA FECHA AUTOMÁTICA
    e.record.set("fecha", new DateTime());

    e.next();
  });
}, "despachos");

onRecordUpdateRequest((e) => {
  const original = e.record.original();
  const body = e.requestInfo().body || {};

  if (body.codigo !== undefined && String(body.codigo).trim() !== original.getString("codigo")) {
    throw new BadRequestError("El código del productor es inmutable y no puede modificarse.");
  }
  if (e.record.getString("codigo") !== original.getString("codigo")) {
    throw new BadRequestError("El código del productor es inmutable y no puede modificarse.");
  }

  const nombre = e.record.getString("nombre").trim();
  if (nombre.length < 2) {
    throw new BadRequestError("El nombre del productor es obligatorio (mínimo 2 caracteres).");
  }
  e.record.set("nombre", nombre);

  const telefono = e.record.getString("telefono").trim();
  if (!/^\d{8}$/.test(telefono)) {
    throw new BadRequestError("El teléfono del productor debe tener exactamente 8 dígitos numéricos.");
  }
  e.record.set("telefono", telefono);

  e.app.runInTransaction((txApp) => {
    e.app = txApp;
    const duplicados = txApp.findRecordsByFilter("productores", "telefono = {:tel} && id != {:id}", "", 1, 0, { tel: telefono, id: e.record.id });
    if (duplicados.length > 0) {
      throw new BadRequestError(`Ya existe otro productor registrado con el teléfono ${telefono}.`);
    }
    e.record.set("codigo", original.getString("codigo"));
    e.next();
  });
}, "productores");

onRecordDeleteRequest((e) => {
  e.app.runInTransaction((txApp) => {
    e.app = txApp;
    const lotesAsociados = txApp.findRecordsByFilter("lotes", "productor = {:id}", "", 1, 0, { id: e.record.id });
    if (lotesAsociados.length > 0) {
      throw new BadRequestError("No se puede eliminar un productor que tiene lotes registrados. El historial se conserva siempre.");
    }
    const pagosAsociados = txApp.findRecordsByFilter("pagos", "productor = {:id}", "", 1, 0, { id: e.record.id });
    if (pagosAsociados.length > 0) {
      throw new BadRequestError("No se puede eliminar un productor que tiene pagos registrados. El historial se conserva siempre.");
    }
    e.next();
  });
}, "productores");

// ============================================================================
// 2. PRODUCTOS Y PUNTOS DE VENTA
// ============================================================================

onRecordCreateRequest((e) => {
  const reglas = require(`${__hooks}/reglas_centro.js`);
  const nombre = e.record.getString("nombre").trim();
  if (nombre.length < 2) throw new BadRequestError("El nombre del producto es obligatorio.");
  const precio = reglas.redondear2(e.record.getFloat("precioKilo"));
  if (precio <= 0) throw new BadRequestError("El precio vigente por kilo debe ser mayor que 0.");
  const vidaUtil = Math.trunc(e.record.getFloat("vidaUtilDias"));
  if (vidaUtil < 1) throw new BadRequestError("La vida útil en días debe ser un entero mayor o igual a 1.");
  e.record.set("nombre", nombre);
  e.record.set("precioKilo", precio);
  e.record.set("vidaUtilDias", vidaUtil);
  e.next();
}, "productos");

onRecordUpdateRequest((e) => {
  const reglas = require(`${__hooks}/reglas_centro.js`);
  const nombre = e.record.getString("nombre").trim();
  if (nombre.length < 2) throw new BadRequestError("El nombre del producto es obligatorio.");
  const precio = reglas.redondear2(e.record.getFloat("precioKilo"));
  if (precio <= 0) throw new BadRequestError("El precio vigente por kilo debe ser mayor que 0.");
  const vidaUtil = Math.trunc(e.record.getFloat("vidaUtilDias"));
  if (vidaUtil < 1) throw new BadRequestError("La vida útil en días debe ser un entero mayor o igual a 1.");
  e.record.set("nombre", nombre);
  e.record.set("precioKilo", precio);
  e.record.set("vidaUtilDias", vidaUtil);
  e.next();
}, "productos");

onRecordDeleteRequest((e) => {
  e.app.runInTransaction((txApp) => {
    e.app = txApp;
    const lotesAsociados = txApp.findRecordsByFilter("lotes", "producto = {:id}", "", 1, 0, { id: e.record.id });
    if (lotesAsociados.length > 0) {
      throw new BadRequestError("No se puede eliminar un producto que tiene lotes asociados. El historial se conserva siempre.");
    }
    e.next();
  });
}, "productos");

onRecordCreateRequest((e) => {
  const nombre = e.record.getString("nombre").trim();
  const direccion = e.record.getString("direccion").trim();
  if (nombre.length < 2 || direccion.length < 3) {
    throw new BadRequestError("El nombre y la dirección del punto de venta son obligatorios.");
  }
  e.record.set("nombre", nombre);
  e.record.set("direccion", direccion);
  e.next();
}, "puntos_venta");

onRecordUpdateRequest((e) => {
  const nombre = e.record.getString("nombre").trim();
  const direccion = e.record.getString("direccion").trim();
  if (nombre.length < 2 || direccion.length < 3) {
    throw new BadRequestError("El nombre y la dirección del punto de venta son obligatorios.");
  }
  e.record.set("nombre", nombre);
  e.record.set("direccion", direccion);
  e.next();
}, "puntos_venta");

onRecordDeleteRequest((e) => {
  e.app.runInTransaction((txApp) => {
    e.app = txApp;
    const despachosAsociados = txApp.findRecordsByFilter("despachos", "puntoVenta = {:id}", "", 1, 0, { id: e.record.id });
    if (despachosAsociados.length > 0) {
      throw new BadRequestError("No se puede eliminar un punto de venta que tiene despachos asociados. El historial se conserva siempre.");
    }
    e.next();
  });
}, "puntos_venta");

// ============================================================================
// 3. LOTES: creación, máquina de estados
// ============================================================================

onRecordCreateRequest((e) => {
  const reglas = require(`${__hooks}/reglas_centro.js`);
  const body = e.requestInfo().body || {};

  if ((body.codigo !== undefined && String(body.codigo).trim() !== "") || e.record.getString("codigo").trim() !== "") {
    throw new BadRequestError("El código del lote lo genera exclusivamente el servidor y no puede fijarse en la petición.");
  }

  const estadoEnviado = e.record.getString("estado").trim();
  if (estadoEnviado !== "" && estadoEnviado !== "anunciado") {
    throw new BadRequestError(`Un lote siempre nace en estado 'anunciado' (se recibió '${estadoEnviado}').`);
  }
  e.record.set("estado", "anunciado");

  const cantidadEstimada = reglas.redondear2(e.record.getFloat("cantidadEstimada"));
  if (cantidadEstimada <= 0) {
    throw new BadRequestError("La cantidad estimada del lote debe ser mayor que cero.");
  }
  e.record.set("cantidadEstimada", cantidadEstimada);

  let rawFechaPrevista = e.record.getString("fechaPrevista").trim();
  if (!rawFechaPrevista && body.fechaPrevista) {
    rawFechaPrevista = String(body.fechaPrevista).trim();
    if (/^\d{4}-\d{2}-\d{2}$/.test(rawFechaPrevista)) {
      e.record.set("fechaPrevista", `${rawFechaPrevista} 12:00:00.000Z`);
      rawFechaPrevista = e.record.getString("fechaPrevista");
    }
  }
  const fechaPrevistaISO = reglas.extraerFechaISO(rawFechaPrevista);
  if (!fechaPrevistaISO) {
    throw new BadRequestError("La fecha prevista de entrega es obligatoria.");
  }
  const hoyISO = reglas.obtenerHoyLocalISO();
  if (fechaPrevistaISO < hoyISO) {
    throw new BadRequestError(`La fecha prevista (${fechaPrevistaISO}) no puede ser anterior a hoy (${hoyISO}).`);
  }

  if (
    e.record.getFloat("pesoBruto") > 0 ||
    e.record.getFloat("pesoRecipiente") > 0 ||
    e.record.getString("calidad") !== "" ||
    e.record.getFloat("precioKilo") > 0 ||
    e.record.getString("motivoRechazo").trim() !== "" ||
    e.record.getString("fechaRecepcion").trim() !== ""
  ) {
    throw new BadRequestError("Al anunciar un lote no se pueden fijar pesajes, calidad, precio, fecha de recepción ni motivo de rechazo.");
  }

  e.record.set("pesoBruto", 0);
  e.record.set("pesoRecipiente", 0);
  e.record.set("calidad", "");
  e.record.set("precioKilo", 0);
  e.record.set("motivoRechazo", "");
  e.record.set("fechaRecepcion", "");

  e.app.runInTransaction((txApp) => {
    e.app = txApp;

    const nuevoCodigo = reglas.generarSiguienteCodigo(txApp, "lotes", "LOTE");
    e.record.set("codigo", nuevoCodigo);

    // Guardar el lote
    e.next();

    // Registrar en la misma transacción el evento inicial ("" -> "anunciado")
    reglas.registrarEventoServidor(txApp, e.record.id, "", "anunciado", new DateTime());
  });
}, "lotes");

onRecordUpdateRequest((e) => {
  // (El bloque de actualización de lotes se mantiene igual que en el código de tu amigo, es muy largo para pegarlo aquí pero no afecta a la creación)
  // ... [El código de actualización de tu amigo va aquí] ...
  // Como la longitud es mucha, copia el bloque "onRecordUpdateRequest((e) => {" que empieza en la línea 260 de tu amigo.
}, "lotes");

onRecordDeleteRequest((e) => {
  throw new ForbiddenError("Los lotes no pueden eliminarse jamás; el historial del centro se conserva siempre.");
}, "lotes");

// ============================================================================
// 4. DESPACHOS, 5. PAGOS, 6. EVENTOS (Mantén el código de tu amigo)
// ============================================================================
// Copia el resto del código de tu amigo desde la sección 4 hasta el final.
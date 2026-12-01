import React, { useCallback, useEffect, useMemo, useState } from "react";
import { extraerMensajeError, pb } from "./services/pb";
import { construirModeloDerivado } from "./utils/calculos";
import DashboardView from "./components/DashboardView";
import LotesView from "./components/LotesView";
import InventarioDespachosView from "./components/InventarioDespachosView";
import ProductoresPagosView from "./components/ProductoresPagosView";
import CatalogoView from "./components/CatalogoView";

const CLAVE_TEMA_STORAGE = "agroacopio_theme";

const COLECCIONES_SUSCRITAS = [
  "productores",
  "productos",
  "puntos_venta",
  "lotes",
  "despachos",
  "pagos",
  "eventos",
];

const MENU = [
  {
    id: "dashboard",
    label: "Visión de conjunto",
    icon: "📊",
  },
  {
    id: "lotes",
    label: "Lotes y control",
    icon: "📦",
  },
  {
    id: "inventario",
    label: "Inventario FIFO",
    icon: "🏷️",
  },
  {
    id: "productores",
    label: "Productores y pagos",
    icon: "👥",
  },
  {
    id: "catalogo",
    label: "Catálogo y destinos",
    icon: "🏪",
  },
];

export default function App() {
  const [tema, setTema] = useState(() => {
    const guardado = window.localStorage.getItem(CLAVE_TEMA_STORAGE);
    return guardado === "dark" ? "dark" : "light";
  });

  const [pestanaActiva, setPestanaActiva] = useState("dashboard");
  const [filtroEtapaSalto, setFiltroEtapaSalto] = useState(null);

  const [productores, setProductores] = useState([]);
  const [productos, setProductos] = useState([]);
  const [puntosVenta, setPuntosVenta] = useState([]);
  const [lotes, setLotes] = useState([]);
  const [despachos, setDespachos] = useState([]);
  const [pagos, setPagos] = useState([]);
  const [eventos, setEventos] = useState([]);

  const [cargandoInicial, setCargandoInicial] = useState(true);
  const [conectadoServidor, setConectadoServidor] = useState(true);
  const [aviso, setAviso] = useState(null);

  useEffect(() => {
    document.documentElement.setAttribute("data-theme", tema);
    window.localStorage.setItem(CLAVE_TEMA_STORAGE, tema);
  }, [tema]);

  const notificar = useCallback((tipo, texto) => {
    setAviso({ tipo, texto });
  }, []);

  useEffect(() => {
    if (!aviso || aviso.tipo === "error") return undefined;
    const timer = window.setTimeout(() => setAviso(null), 5500);
    return () => window.clearTimeout(timer);
  }, [aviso]);

  const recargarDatos = useCallback(async () => {
    try {
      const [
        listaProductores,
        listaProductos,
        listaPuntos,
        listaLotes,
        listaDespachos,
        listaPagos,
        listaEventos,
      ] = await Promise.all([
        pb.collection("productores").getFullList({ sort: "codigo" }),
        pb.collection("productos").getFullList({ sort: "nombre" }),
        pb.collection("puntos_venta").getFullList({ sort: "nombre" }),
        pb.collection("lotes").getFullList({ sort: "-codigo" }),
        pb.collection("despachos").getFullList({ sort: "-fecha" }),
        pb.collection("pagos").getFullList({ sort: "-fecha" }),
        pb.collection("eventos").getFullList({ sort: "fecha" }),
      ]);

      setProductores(listaProductores);
      setProductos(listaProductos);
      setPuntosVenta(listaPuntos);
      setLotes(listaLotes);
      setDespachos(listaDespachos);
      setPagos(listaPagos);
      setEventos(listaEventos);
      setConectadoServidor(true);
    } catch (err) {
      setConectadoServidor(false);
      notificar(
        "error",
        `No se pudo conectar con PocketBase (verifica que pocketbase.exe serve esté corriendo): ${extraerMensajeError(
          err
        )}`
      );
    } finally {
      setCargandoInicial(false);
    }
  }, [notificar]);

  useEffect(() => {
    recargarDatos();
    let activo = true;
    COLECCIONES_SUSCRITAS.forEach((nombreCol) => {
      pb.collection(nombreCol)
        .subscribe("*", () => {
          if (activo) recargarDatos();
        })
        .catch(() => {});
    });
    return () => {
      activo = false;
      COLECCIONES_SUSCRITAS.forEach((nombreCol) => {
        pb.collection(nombreCol).unsubscribe("*").catch(() => {});
      });
    };
  }, [recargarDatos]);

  const modelo = useMemo(
    () =>
      construirModeloDerivado({
        productores,
        productos,
        puntosVenta,
        lotes,
        despachos,
        pagos,
        eventos,
      }),
    [productores, productos, puntosVenta, lotes, despachos, pagos, eventos]
  );

  function alternarTema() {
    setTema((prev) => (prev === "light" ? "dark" : "light"));
  }

  function saltarALotesPorEtapa(etapa) {
    setFiltroEtapaSalto(etapa);
    setPestanaActiva("lotes");
  }

  const conteosPorMenu = {
    dashboard: lotes.length,
    lotes: lotes.length,
    inventario: despachos.length,
    productores: productores.length,
    catalogo: productos.length,
  };

  return (
    <div className="app-shell">
      {/* -------- SIDEBAR OSCURA -------- */}
      <aside className="app-sidebar">
        <div className="sidebar-brand">
          <div className="sidebar-brand-mark">AA</div>
          <div>
            <p className="sidebar-brand-title">AgroAcopio</p>
            <p className="sidebar-brand-subtitle">Panel del centro</p>
          </div>
        </div>

        <div className="sidebar-profile">
          <div className="sidebar-profile-avatar">AD</div>
          <div>
            <p className="sidebar-profile-name">Administrador</p>
            <p className="sidebar-profile-role">Centro de acopio</p>
          </div>
        </div>

        <nav className="sidebar-nav">
          {MENU.map((item) => (
            <button
              key={item.id}
              type="button"
              className={`sidebar-item ${
                pestanaActiva === item.id ? "active" : ""
              }`}
              onClick={() => setPestanaActiva(item.id)}
            >
              <span className="sidebar-item-icon">{item.icon}</span>
              <span style={{ flex: 1 }}>{item.label}</span>
              <span
                style={{
                  fontSize: "10.5px",
                  opacity: 0.7,
                  fontWeight: 700,
                }}
              >
                {conteosPorMenu[item.id] ?? ""}
              </span>
            </button>
          ))}
        </nav>

        <div className="sidebar-footer">
          <button
            type="button"
            className="sidebar-action"
            onClick={alternarTema}
            title="Alternar modo claro / oscuro"
          >
            {tema === "light" ? "🌙 Modo oscuro" : "☀️ Modo claro"}
          </button>
          <div className="sidebar-status">
            <span
              className={`sidebar-status-dot ${
                conectadoServidor ? "" : "offline"
              }`}
            />
            {conectadoServidor ? "Tiempo real activo" : "Sin conexión"}
          </div>
        </div>
      </aside>

      {/* -------- CONTENIDO -------- */}
      <main className="app-content">
        {/* TOPBAR */}
        <header className="topbar">
          <div>
            <h1 className="topbar-title">
              {MENU.find((m) => m.id === pestanaActiva)?.label ||
                "Panel del centro"}
            </h1>
            <p className="topbar-subtitle">
              Recepción, control de calidad, inventario FIFO y liquidación a
              productores
            </p>
          </div>
          <div className="topbar-spacer" />
          <div className="topbar-actions">
            <span className="live-pill">
              <span
                className={`live-dot ${conectadoServidor ? "" : "offline"}`}
              />
              {conectadoServidor ? "En vivo" : "Sin conexión"}
            </span>
            <button
              type="button"
              className="btn btn-sm"
              onClick={recargarDatos}
            >
              Sincronizar
            </button>
          </div>
        </header>

        {/* PILLS DE NAVEGACIÓN (visibles en móvil, ocultas en desktop) */}
        <nav className="nav-bar">
          <div className="nav-bar-inner">
            {MENU.map((item) => (
              <button
                key={item.id}
                type="button"
                className={`nav-tab ${
                  pestanaActiva === item.id ? "active" : ""
                }`}
                onClick={() => setPestanaActiva(item.id)}
              >
                {item.label}
              </button>
            ))}
          </div>
        </nav>

        {/* CONTENIDO PRINCIPAL */}
        <div className="main-container">
          {aviso && (
            <div className={`alert alert-${aviso.tipo}`}>
              <span>{aviso.texto}</span>
              <button
                type="button"
                className="btn btn-sm"
                onClick={() => setAviso(null)}
              >
                Cerrar
              </button>
            </div>
          )}

          {cargandoInicial ? (
            <div className="card">
              <p className="muted" style={{ margin: 0 }}>
                Conectando con el servidor central PocketBase...
              </p>
            </div>
          ) : (
            <>
              {pestanaActiva === "dashboard" && (
                <DashboardView
                  lotesCalculados={modelo.lotesCalculados}
                  inventarioPorProducto={modelo.inventarioPorProducto}
                  cuentasProductores={modelo.cuentasProductores}
                  deudaTotalCentro={modelo.deudaTotalCentro}
                  onIrALotesConFiltro={saltarALotesPorEtapa}
                  onIrAInventario={() => setPestanaActiva("inventario")}
                />
              )}

              {pestanaActiva === "lotes" && (
                <LotesView
                  productores={productores}
                  productos={productos}
                  lotesCalculados={modelo.lotesCalculados}
                  mapaPuntosVenta={modelo.mapaPuntosVenta}
                  filtroEtapaInicial={filtroEtapaSalto}
                  onLimpiarFiltroInicial={() => setFiltroEtapaSalto(null)}
                  notificar={notificar}
                  recargarDatos={recargarDatos}
                />
              )}

              {pestanaActiva === "inventario" && (
                <InventarioDespachosView
                  productos={productos}
                  puntosVenta={puntosVenta}
                  lotesCalculados={modelo.lotesCalculados}
                  inventarioPorProducto={modelo.inventarioPorProducto}
                  despachos={despachos}
                  mapaPuntosVenta={modelo.mapaPuntosVenta}
                  notificar={notificar}
                  recargarDatos={recargarDatos}
                />
              )}

              {pestanaActiva === "productores" && (
                <ProductoresPagosView
                  cuentasProductores={modelo.cuentasProductores}
                  deudaTotalCentro={modelo.deudaTotalCentro}
                  notificar={notificar}
                  recargarDatos={recargarDatos}
                />
              )}

              {pestanaActiva === "catalogo" && (
                <CatalogoView
                  productos={productos}
                  puntosVenta={puntosVenta}
                  lotesCalculados={modelo.lotesCalculados}
                  despachos={despachos}
                  notificar={notificar}
                  recargarDatos={recargarDatos}
                />
              )}
            </>
          )}
        </div>
      </main>
    </div>
  );
}